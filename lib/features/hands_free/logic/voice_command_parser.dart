/// Voice commands supported in Hands-Free Kitchen Mode (on-device Turkish STT).
enum KitchenVoiceCommand {
  nextStep,
  previousStep,
  repeatStep,
  startTimer,
  pauseTimer,
}

/// Deterministic parser matching Turkish spoken transcripts to the 4-5 core
/// hands-free cooking commands ("sonraki", "önceki", "tekrar oku", "sayaç başlat").
abstract final class VoiceCommandParser {
  static KitchenVoiceCommand? parse(String rawTranscript) {
    final normalized = _normalizeTurkish(rawTranscript);
    if (normalized.isEmpty) return null;

    if (normalized.contains('sonraki') ||
        normalized.contains('ileri') ||
        normalized.contains('gec')) {
      return KitchenVoiceCommand.nextStep;
    }

    if (normalized.contains('onceki') || normalized.contains('geri')) {
      return KitchenVoiceCommand.previousStep;
    }

    if (normalized.contains('tekrar') ||
        normalized.contains('oku') ||
        normalized.contains('anlamadim')) {
      return KitchenVoiceCommand.repeatStep;
    }

    if ((normalized.contains('sayac') || normalized.contains('zamanlayici')) &&
        (normalized.contains('durdur') || normalized.contains('dur'))) {
      return KitchenVoiceCommand.pauseTimer;
    }

    if (normalized.contains('sayac') ||
        normalized.contains('zamanlayici') ||
        normalized.contains('baslat')) {
      return KitchenVoiceCommand.startTimer;
    }

    if (normalized.contains('durdur')) {
      return KitchenVoiceCommand.pauseTimer;
    }

    return null;
  }

  static String _normalizeTurkish(String input) {
    return input
        .replaceAll('İ', 'i')
        .replaceAll('I', 'i')
        .toLowerCase()
        .replaceAll('\u0307', '')
        .replaceAll('ç', 'c')
        .replaceAll('ğ', 'g')
        .replaceAll('ı', 'i')
        .replaceAll('ö', 'o')
        .replaceAll('ş', 's')
        .replaceAll('ü', 'u')
        .trim();
  }
}
