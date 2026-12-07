import 'dart:io';

import 'package:flutter/material.dart';

import '../models/media_art.dart';
import '../theme.dart';

/// Ícono de Material para cada [MediaArt].
IconData artIcon(MediaArt art) {
  switch (art) {
    case MediaArt.music:
      return Icons.music_note_rounded;
    case MediaArt.guitar:
      return Icons.music_note_outlined;
    case MediaArt.piano:
      return Icons.piano_rounded;
    case MediaArt.mic:
      return Icons.mic_rounded;
    case MediaArt.news:
      return Icons.newspaper_rounded;
    case MediaArt.podcast:
      return Icons.podcasts_rounded;
    case MediaArt.club:
      return Icons.graphic_eq_rounded;
    case MediaArt.kids:
      return Icons.child_care_rounded;
    case MediaArt.heart:
      return Icons.favorite_rounded;
    case MediaArt.star:
      return Icons.star_rounded;
    case MediaArt.vinyl:
      return Icons.album_rounded;
    case MediaArt.headphones:
      return Icons.headphones_rounded;
    case MediaArt.dj:
      return Icons.surround_sound_rounded;
    case MediaArt.jazz:
      return Icons.piano_outlined;
    case MediaArt.latin:
      return Icons.local_fire_department_rounded;
    case MediaArt.chill:
      return Icons.nightlight_round;
  }
}

/// Muestra la imagen propia de una pista/radio, o su ícono si no tiene.
class MediaArtThumb extends StatelessWidget {
  const MediaArtThumb({
    super.key,
    required this.art,
    this.imagePath,
    this.size = 28,
    this.highlighted = false,
  });

  final MediaArt? art;
  final String? imagePath;
  final double size;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final path = imagePath;
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.28),
          child: Image.file(
            file,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stack) => _icon(context),
          ),
        );
      }
    }
    return _icon(context);
  }

  Widget _icon(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        color: highlighted
            ? colors.accent.withValues(alpha: 0.18)
            : colors.iconBg,
      ),
      child: Icon(
        artIcon(art ?? MediaArt.music),
        size: size * 0.56,
        color: highlighted ? colors.accent : colors.iconFg,
      ),
    );
  }
}
