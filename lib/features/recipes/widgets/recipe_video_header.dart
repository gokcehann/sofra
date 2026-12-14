import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/food_network_image.dart';

/// Module 5: Embedded YouTube Video Player powered directly by Firestore `video_id`.
/// Zero YouTube Data API quota usage. Displays a crisp Stitch thumbnail preview
/// until the user taps Play, then mounts an inline embedded [YoutubePlayer].
class RecipeVideoHeader extends StatefulWidget {
  const RecipeVideoHeader({
    super.key,
    required this.videoId,
    required this.imageUrl,
    required this.durationLabel,
    required this.isFavorite,
    required this.onFavoriteTap,
  });

  final String videoId;
  final String imageUrl;
  final String durationLabel;
  final bool isFavorite;
  final VoidCallback onFavoriteTap;

  @override
  State<RecipeVideoHeader> createState() => _RecipeVideoHeaderState();
}

class _RecipeVideoHeaderState extends State<RecipeVideoHeader> {
  YoutubePlayerController? _controller;
  bool _isPlayingVideo = false;
  int? _errorCode;

  void _onControllerUpdate() {
    final ctrl = _controller;
    if (!mounted || ctrl == null) return;
    final nextError = ctrl.value.hasError ? ctrl.value.errorCode : null;
    if (nextError != _errorCode) {
      setState(() => _errorCode = nextError);
    }
  }

  void _startVideo() {
    final raw = widget.videoId.trim();
    final resolvedId = YoutubePlayer.convertUrlToId(raw) ?? raw;
    if (resolvedId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bu tarif için video kimliği henüz eklenmemiş.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_controller == null) {
      _controller = YoutubePlayerController(
        initialVideoId: resolvedId,
        flags: const YoutubePlayerFlags(
          autoPlay: true,
          mute: false,
          enableCaption: false,
          forceHD: false,
          useHybridComposition: true,
        ),
      )..addListener(_onControllerUpdate);
    } else {
      _controller!.play();
    }
    setState(() {
      _errorCode = null;
      _isPlayingVideo = true;
    });
  }

  void _closeVideo() {
    if (_errorCode != null) {
      _controller?.removeListener(_onControllerUpdate);
      _controller?.dispose();
      _controller = null;
    } else {
      _controller?.pause();
    }
    setState(() {
      _isPlayingVideo = false;
      _errorCode = null;
    });
  }

  String _errorMessageForCode(int code) {
    if (code == 101 || code == 150) {
      return 'Bu videonun sahibi uygulama içi gömülü oynatmayı kapatmış (Kod: $code). Gömülü oynatmaya açık bir YouTube video ID\'si tanımlanmalı.';
    }
    if (code == 100) {
      return 'Video YouTube\'da bulunamadı veya gizli (Kod: 100).';
    }
    return 'Video şu an yüklenemedi (YouTube Kod: $code).';
  }

  @override
  void dispose() {
    _controller?.removeListener(_onControllerUpdate);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isPlayingVideo && _controller != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard + 4),
        child: Stack(
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: YoutubePlayer(
                controller: _controller!,
                showVideoProgressIndicator: true,
                progressIndicatorColor: AppColors.gold,
                progressColors: const ProgressBarColors(
                  playedColor: AppColors.primary,
                  handleColor: AppColors.gold,
                ),
              ),
            ),
            if (_errorCode != null)
              Positioned.fill(
                child: Container(
                  color: const Color(0xEE1E1B1B),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.videocam_off_rounded,
                        color: AppColors.gold,
                        size: 34,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _errorMessageForCode(_errorCode!),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: _closeVideo,
                        style: TextButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                        ),
                        child: const Text('Kapak Görseline Dön'),
                      ),
                    ],
                  ),
                ),
              ),
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: _closeVideo,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Color(0xAA000000),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radiusCard + 4),
      child: SizedBox(
        height: 215,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            FoodNetworkImage(imageUrl: widget.imageUrl),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x33000000),
                    Color(0x22000000),
                    Color(0x99000000),
                  ],
                ),
              ),
            ),
            // Top bar overlays
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.hd_outlined,
                          size: 14,
                          color: AppColors.textPrimary,
                        ),
                        SizedBox(width: 4),
                        Text(
                          '1080p',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: widget.onFavoriteTap,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        widget.isFavorite
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        size: 20,
                        color: widget.isFavorite
                            ? AppColors.primary
                            : AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Center Burgundy Play Button
            Center(
              child: GestureDetector(
                onTap: _startVideo,
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.94),
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x55000000),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              ),
            ),
            // Bottom Video Caption + Duration
            Positioned(
              left: 14,
              right: 14,
              bottom: 12,
              child: Row(
                children: [
                  const Expanded(
                    child: Row(
                      children: [
                        Icon(
                          Icons.play_circle_outline_rounded,
                          color: AppColors.gold,
                          size: 16,
                        ),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Şefin Püf Noktalarıyla Adım Adım',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xAA000000),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      widget.durationLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
