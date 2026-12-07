import 'package:flutter/material.dart';

import '../models/station.dart';
import '../theme.dart';
import 'media_art_thumb.dart';

/// Carrusel horizontal con el ícono (o imagen) y el nombre de cada pista de la
/// radio. Reemplaza al dial de FM: se desliza con el dedo y se toca una tarjeta
/// para sintonizar esa pista.
class TrackCarousel extends StatefulWidget {
  const TrackCarousel({
    super.key,
    required this.tracks,
    required this.activeTrackId,
    required this.isPlaying,
    required this.onSelect,
    required this.onEdit,
  });

  final List<Track> tracks;
  final String? activeTrackId;
  final bool isPlaying;
  final ValueChanged<Track> onSelect;
  final ValueChanged<Track> onEdit;

  static const double cardWidth = 104;
  static const double gap = 10;
  static const double cardHeight = 112;

  @override
  State<TrackCarousel> createState() => _TrackCarouselState();
}

class _TrackCarouselState extends State<TrackCarousel> {
  final ScrollController _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _centerActive());
  }

  @override
  void didUpdateWidget(covariant TrackCarousel old) {
    super.didUpdateWidget(old);
    if (old.activeTrackId != widget.activeTrackId ||
        old.tracks.length != widget.tracks.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _centerActive());
    }
  }

  /// Deja la pista activa al centro del carrusel.
  void _centerActive() {
    if (!mounted || !_controller.hasClients) return;
    final position = _controller.position;
    if (!position.hasContentDimensions) return;

    final index = widget.tracks.indexWhere(
      (t) => t.id == widget.activeTrackId,
    );
    if (index < 0) return;

    final target =
        (index * (TrackCarousel.cardWidth + TrackCarousel.gap)) +
        (TrackCarousel.cardWidth / 2) -
        (position.viewportDimension / 2);
    _controller.animateTo(
      target.clamp(position.minScrollExtent, position.maxScrollExtent),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tracks.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: TrackCarousel.cardHeight + 8,
      child: ListView.separated(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: widget.tracks.length,
        separatorBuilder: (context, i) => const SizedBox(
          width: TrackCarousel.gap,
        ),
        itemBuilder: (context, i) {
          final track = widget.tracks[i];
          final selected = track.id == widget.activeTrackId;
          return _TrackCard(
            track: track,
            selected: selected,
            isPlaying: widget.isPlaying && selected,
            onTap: () => widget.onSelect(track),
            onLongPress: () => widget.onEdit(track),
          );
        },
      ),
    );
  }
}

class _TrackCard extends StatelessWidget {
  const _TrackCard({
    required this.track,
    required this.selected,
    required this.isPlaying,
    required this.onTap,
    required this.onLongPress,
  });

  final Track track;
  final bool selected;
  final bool isPlaying;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: TrackCarousel.cardWidth,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: selected ? colors.accentSoft : colors.surface,
          border: Border.all(
            color: selected ? colors.accent : colors.border,
            width: selected ? 1.6 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: colors.accent.withValues(alpha: 0.16),
                    blurRadius: 14,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                MediaArtThumb(
                  art: track.art,
                  imagePath: track.imagePath,
                  size: 30,
                  highlighted: selected,
                ),
                const Spacer(),
                if (isPlaying)
                  Icon(
                    Icons.graphic_eq_rounded,
                    size: 14,
                    color: colors.accent,
                  )
                else if (selected)
                  Icon(
                    Icons.more_horiz_rounded,
                    size: 14,
                    color: colors.accent,
                  ),
              ],
            ),
            const Spacer(),
            Text(
              track.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                height: 1.2,
                fontWeight: FontWeight.w600,
                color: selected ? colors.highlightText : colors.body,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              track.isLiveStream ? 'EN VIVO' : track.frequencyLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 9.5, color: colors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
