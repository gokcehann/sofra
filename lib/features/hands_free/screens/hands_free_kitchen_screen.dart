import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/food_network_image.dart';
import '../../../data/models/recipe.dart';
import '../logic/voice_command_parser.dart';

/// Module 7: Hands-Free Kitchen Mode ("Eller Serbest Mutfak Modu").
/// - High-contrast large typography for countertop readability
/// - Keeps screen awake via `wakelock_plus`
/// - Built-in circular countdown timer (+1 Dk, Durdur/Başlat, Sıfırla)
/// - On-device Turkish STT/TTS supporting:
///   "sonraki", "önceki", "tekrar oku", "sayaç başlat", "sayaç durdur"
/// Faithfully mirrors Stitch design `eller_serbest_mutfak_modu_2`.
class HandsFreeKitchenScreen extends StatefulWidget {
  const HandsFreeKitchenScreen({
    super.key,
    required this.recipe,
    this.initialStepIndex = 0,
  });

  final Recipe recipe;
  final int initialStepIndex;

  @override
  State<HandsFreeKitchenScreen> createState() => _HandsFreeKitchenScreenState();
}

class _HandsFreeKitchenScreenState extends State<HandsFreeKitchenScreen> {
  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();

  late int _currentStepIndex;
  late int _totalStepSeconds;
  late int _remainingSeconds;

  Timer? _countdownTimer;
  bool _isTimerRunning = false;
  bool _ttsMuted = false;

  bool _sttAvailable = false;
  bool _isListening = false;
  bool _isSpeaking = false;
  bool _handledCurrentSession = false;
  bool _autoResumeListening = true;
  DateTime? _lastVoiceCommandAt;
  String _voiceStatusText = 'Dinlemek için mikrofona dokun veya komut seç';
  String? _lastRecognizedCommand;

  RecipeStep get _activeStep => widget.recipe.steps[_currentStepIndex];

  @override
  void initState() {
    super.initState();
    _currentStepIndex = widget.initialStepIndex.clamp(
      0,
      math.max(0, widget.recipe.steps.length - 1),
    );
    _syncTimerWithCurrentStep();
    _initKitchenHardware();
  }

  Future<void> _initKitchenHardware() async {
    // Prevent screen sleep while cooking
    try {
      await WakelockPlus.enable();
    } catch (_) {}

    // Configure Turkish TTS with completion callback so STT never hears TTS
    try {
      await _tts.setLanguage('tr-TR');
      await _tts.setSpeechRate(0.48);
      await _tts.setPitch(1.0);
      _tts.setCompletionHandler(_onTtsFinished);
      _tts.setCancelHandler(() {
        _isSpeaking = false;
      });
      _tts.setErrorHandler((_) {
        _isSpeaking = false;
      });
    } catch (_) {}

    // Initialize on-device Speech Recognition
    try {
      final available = await _stt.initialize(
        onStatus: (status) {
          if (!mounted) return;
          if (status == 'done' || status == 'notListening') {
            setState(() => _isListening = false);
          }
        },
        onError: (err) {
          if (!mounted) return;
          setState(() {
            _isListening = false;
            _voiceStatusText = 'Sesli komut beklemede · Tekrar dokun';
          });
        },
      );
      if (mounted) {
        setState(() {
          _sttAvailable = available;
          _voiceStatusText = available
              ? 'Adım okunuyor... Bitince dinlemeye geçilecek'
              : 'Cihaz içi mikrofon izni gerekli (hızlı komutları kullanabilirsin)';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _sttAvailable = false;
          _voiceStatusText = 'Hızlı komut tuşları hazır';
        });
      }
    }

    // Read the first active step aloud automatically (STT starts right after)
    await _speakCurrentStep();
  }

  void _onTtsFinished() {
    _isSpeaking = false;
    if (!mounted || !_sttAvailable || !_autoResumeListening) return;
    Future<void>.delayed(const Duration(milliseconds: 200), () {
      if (!mounted || _isSpeaking || _isListening || !_autoResumeListening) {
        return;
      }
      _startListening();
    });
  }

  void _syncTimerWithCurrentStep() {
    _countdownTimer?.cancel();
    _isTimerRunning = false;
    _totalStepSeconds = _activeStep.timerSeconds ?? 300;
    _remainingSeconds = _totalStepSeconds;
  }

  Future<void> _speak(String text) async {
    if (_ttsMuted) {
      _isSpeaking = false;
      if (_sttAvailable && _autoResumeListening && !_isListening) {
        await _startListening();
      }
      return;
    }
    try {
      // Stop microphone while TTS speaks so the phone doesn't hear itself
      if (_isListening) {
        await _stt.stop();
        if (mounted) setState(() => _isListening = false);
      }
      _isSpeaking = true;
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {
      _isSpeaking = false;
    }
  }

  Future<void> _speakCurrentStep() async {
    final step = _activeStep;
    await _speak('Adım ${step.stepNumber}. ${step.title}. ${step.instruction}');
  }

  Future<void> _startListening() async {
    if (!_sttAvailable || _isListening || _isSpeaking) return;
    try {
      _handledCurrentSession = false;
      setState(() {
        _isListening = true;
        _voiceStatusText =
            'Dinliyor... "Sonraki", "Önceki", "Tekrar Oku", "Sayaç Başlat"';
      });
      await _stt.listen(
        listenOptions: SpeechListenOptions(
          localeId: 'tr_TR',
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(milliseconds: 1200),
          listenMode: ListenMode.confirmation,
          partialResults: true,
        ),
        onResult: (result) {
          if (!mounted || _isSpeaking || _handledCurrentSession) return;

          final words = result.recognizedWords.trim();
          if (words.isEmpty) return;

          final command = VoiceCommandParser.parse(words);
          if (command == null) return;

          // On partial results, wait if user only said "sayaç" so "sayaç durdur"
          // isn't prematurely captured as "sayaç başlat".
          if (!result.finalResult &&
              command == KitchenVoiceCommand.startTimer &&
              !words.toLowerCase().contains('başlat') &&
              !words.toLowerCase().contains('baslat')) {
            return;
          }

          final now = DateTime.now();
          if (_lastVoiceCommandAt != null &&
              now.difference(_lastVoiceCommandAt!) <
                  const Duration(milliseconds: 1500)) {
            return;
          }

          _handledCurrentSession = true;
          _lastVoiceCommandAt = now;
          _stt.stop();
          if (mounted) setState(() => _isListening = false);
          _executeVoiceCommand(command, transcript: words);
        },
      );
    } catch (_) {
      if (mounted) setState(() => _isListening = false);
    }
  }

  Future<void> _stopListening({bool manual = false}) async {
    if (manual) _autoResumeListening = false;
    try {
      await _stt.stop();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _isListening = false;
        _voiceStatusText = 'Sesli asistan duraklatıldı';
      });
    }
  }

  Future<void> _executeVoiceCommand(
    KitchenVoiceCommand command, {
    String? transcript,
  }) async {
    if (!mounted) return;
    setState(() => _lastRecognizedCommand = transcript);
    switch (command) {
      case KitchenVoiceCommand.nextStep:
        await _goToNextStep();
      case KitchenVoiceCommand.previousStep:
        await _goToPreviousStep();
      case KitchenVoiceCommand.repeatStep:
        await _speakCurrentStep();
      case KitchenVoiceCommand.startTimer:
        _startTimer();
        await _speak('Sayaç başlatıldı.');
      case KitchenVoiceCommand.pauseTimer:
        _pauseTimer();
        await _speak('Sayaç durduruldu.');
    }
  }

  Future<void> _goToNextStep() async {
    if (_currentStepIndex < widget.recipe.steps.length - 1) {
      setState(() {
        _currentStepIndex++;
        _syncTimerWithCurrentStep();
      });
      await _speakCurrentStep();
    } else {
      await _speak('Tebrikler! Tüm pişirme adımları tamamlandı. Afiyet olsun!');
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text('Tüm pişirme adımları tamamlandı. Afiyet olsun!'),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    }
  }

  Future<void> _goToPreviousStep() async {
    if (_currentStepIndex > 0) {
      setState(() {
        _currentStepIndex--;
        _syncTimerWithCurrentStep();
      });
      await _speakCurrentStep();
    }
  }

  void _startTimer() {
    if (_isTimerRunning) return;
    if (_remainingSeconds <= 0) {
      _remainingSeconds = _totalStepSeconds;
    }
    setState(() => _isTimerRunning = true);
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _isTimerRunning = false;
        });
        _speak('Süre doldu! Bir sonraki adıma geçebilirsiniz.');
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _pauseTimer() {
    _countdownTimer?.cancel();
    setState(() => _isTimerRunning = false);
  }

  void _addOneMinute() {
    setState(() {
      _remainingSeconds += 60;
      _totalStepSeconds = math.max(_totalStepSeconds, _remainingSeconds);
    });
  }

  void _resetTimer() {
    _countdownTimer?.cancel();
    setState(() {
      _isTimerRunning = false;
      _totalStepSeconds = _activeStep.timerSeconds ?? 300;
      _remainingSeconds = _totalStepSeconds;
    });
  }

  String _formatClock(int totalSec) {
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _tts.stop();
    _stt.stop();
    try {
      WakelockPlus.disable();
    } catch (_) {}
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.recipe.steps;
    final step = _activeStep;
    final stepProgress = (_currentStepIndex + 1) / math.max(1, steps.length);
    final timerProgress = _totalStepSeconds <= 0
        ? 0.0
        : (_remainingSeconds / _totalStepSeconds).clamp(0.0, 1.0);
    final isLastStep = _currentStepIndex == steps.length - 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, size: 24),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Pişirme Modu',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: _ttsMuted ? 'Sesi Aç' : 'Sesi Kapat',
            onPressed: () {
              setState(() => _ttsMuted = !_ttsMuted);
              if (_ttsMuted) {
                _isSpeaking = false;
                _tts.stop();
                if (_sttAvailable && _autoResumeListening && !_isListening) {
                  _startListening();
                }
              }
            },
            icon: Icon(
              _ttsMuted
                  ? Icons.volume_off_rounded
                  : Icons.volume_up_rounded,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 6),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: stepProgress,
            minHeight: 4,
            backgroundColor: AppColors.surfaceRecessed,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              children: [
                // Step Counter & Title Badges
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusPill),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.restaurant_rounded,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Adım ${_currentStepIndex + 1} / ${steps.length}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.goldSoft,
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusPill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.gold,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            step.title,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // High-Contrast Large-Font Active Step Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusCard + 4),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${step.stepNumber}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'AKTİF PİŞİRME AŞAMASI',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: _speakCurrentStep,
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                color: AppColors.surfaceRecessed,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.volume_up_rounded,
                                size: 20,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Oversized high-contrast instruction for countertop distance
                      Text(
                        step.instruction,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.38,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Step Photo + Heat Badge
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          height: 138,
                          width: double.infinity,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              FoodNetworkImage(
                                imageUrl:
                                    step.imageUrl ?? widget.recipe.imageUrl,
                              ),
                              if (step.heatBadge != null)
                                Positioned(
                                  left: 10,
                                  bottom: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xCC1E1B1B),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.local_fire_department_rounded,
                                          size: 14,
                                          color: AppColors.gold,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          step.heatBadge!,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Built-In Countdown Timer Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusCard + 4),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.timer_outlined,
                            color: AppColors.gold,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Adım Sayacı',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _isTimerRunning
                                  ? AppColors.primarySoft
                                  : _remainingSeconds == 0
                                      ? AppColors.successSoft
                                      : AppColors.surfaceRecessed,
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusPill),
                            ),
                            child: Text(
                              _isTimerRunning
                                  ? 'ÇALIŞIYOR'
                                  : _remainingSeconds == 0
                                      ? 'BİTTİ'
                                      : 'HAZIR',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: _isTimerRunning
                                    ? AppColors.primary
                                    : _remainingSeconds == 0
                                        ? AppColors.success
                                        : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: 156,
                        height: 156,
                        child: CustomPaint(
                          painter: _TimerRingPainter(
                            progress: timerProgress,
                            trackColor: AppColors.surfaceRecessed,
                            progressColor: AppColors.gold,
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _formatClock(_remainingSeconds),
                                  style: const TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const Text(
                                  'Kalan Süre',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed:
                                  _isTimerRunning ? _pauseTimer : _startTimer,
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 46),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                              ),
                              icon: Icon(
                                _isTimerRunning
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                size: 20,
                              ),
                              label: Text(
                                _isTimerRunning ? 'Durdur' : 'Başlat',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: _addOneMinute,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(64, 46),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                            ),
                            child: const Text('+1 Dk'),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: _resetTimer,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 46),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                            ),
                            icon: const Icon(Icons.refresh_rounded, size: 17),
                            label: const Text('Sıfırla'),
                          ),
                        ],
                      ),

                      if (step.chefTip != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.goldSoft,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.goldBorder.withValues(alpha: 0.7),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('💡', style: TextStyle(fontSize: 16)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Şefin Pratik İpucu',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.goldDark,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      step.chefTip!,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        height: 1.4,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Voice Assistant Status + Quick Command Chips Card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.graphic_eq_rounded,
                            color: _isListening
                                ? AppColors.primary
                                : AppColors.textMuted,
                            size: 28,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: _isListening
                                            ? AppColors.primary
                                            : AppColors.textMuted,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Text(
                                      'Mutfak Asistanı Aktif',
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _lastRecognizedCommand != null
                                      ? 'Algılandı: "$_lastRecognizedCommand"'
                                      : _voiceStatusText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              if (_isListening) {
                                _stopListening(manual: true);
                              } else {
                                _autoResumeListening = true;
                                _isSpeaking = false;
                                _tts.stop();
                                _startListening();
                              }
                            },
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: _isListening
                                    ? AppColors.primary
                                    : AppColors.surfaceRecessed,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _isListening
                                    ? Icons.mic_rounded
                                    : Icons.mic_none_rounded,
                                color: _isListening
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _VoiceCommandPill(
                              icon: Icons.arrow_forward_rounded,
                              label: 'Sonraki',
                              onTap: () => _executeVoiceCommand(
                                KitchenVoiceCommand.nextStep,
                                transcript: 'sonraki',
                              ),
                            ),
                            const SizedBox(width: 8),
                            _VoiceCommandPill(
                              icon: Icons.arrow_back_rounded,
                              label: 'Önceki',
                              onTap: () => _executeVoiceCommand(
                                KitchenVoiceCommand.previousStep,
                                transcript: 'önceki',
                              ),
                            ),
                            const SizedBox(width: 8),
                            _VoiceCommandPill(
                              icon: Icons.record_voice_over_outlined,
                              label: 'Tekrar Oku',
                              onTap: () => _executeVoiceCommand(
                                KitchenVoiceCommand.repeatStep,
                                transcript: 'tekrar oku',
                              ),
                            ),
                            const SizedBox(width: 8),
                            _VoiceCommandPill(
                              icon: Icons.timer_outlined,
                              label: 'Sayaç Başlat',
                              onTap: () => _executeVoiceCommand(
                                KitchenVoiceCommand.startTimer,
                                transcript: 'sayaç başlat',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Oversized Kitchen-Friendly Bottom Step Controls (56px height)
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 56,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        onPressed:
                            _currentStepIndex > 0 ? _goToPreviousStep : null,
                        icon: const Icon(Icons.arrow_back_rounded, size: 20),
                        label: const Text(
                          'Önceki Adım',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 56,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        onPressed: isLastStep
                            ? () => Navigator.of(context).pop()
                            : _goToNextStep,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                isLastStep ? 'Bitir' : 'Sonraki Adım',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              isLastStep
                                  ? Icons.check_rounded
                                  : Icons.arrow_forward_rounded,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VoiceCommandPill extends StatelessWidget {
  const _VoiceCommandPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppTheme.radiusPill),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppColors.textPrimary),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimerRingPainter extends CustomPainter {
  _TimerRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = 10.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, trackPaint);

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _TimerRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
