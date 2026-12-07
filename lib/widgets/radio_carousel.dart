import 'package:flutter/material.dart';

import '../models/station.dart';
import '../theme.dart';
import 'media_art_thumb.dart';

/// Carrusel horizontal de radios: muestra el ícono y el nombre de cada una.
///
/// Es el selector principal de la app: al tocar una tarjeta se cambia de radio
/// y abajo se muestra el dial de sus pistas.
class RadioCarousel extends StatelessWidget {
  const RadioCarousel({
    super.key,
    required this.radios,
    required this.activeRadioId,
    required this.onSelect,
    required this.onAddRadio,
    required this.onEditRadio,
  });

  final List<RadioStation> radios;
  final String? activeRadioId;
  final ValueChanged<String> onSelect;
  final VoidCallback onAddRadio;
  final ValueChanged<RadioStation> onEditRadio;

  static const double cardWidth = 132;
  static const double cardHeight = 132;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: cardHeight + 10,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: radios.length + 1,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          if (index == radios.length) {
            return _NewRadioCard(onTap: onAddRadio);
          }
          final radio = radios[index];
          return _RadioCard(
            radio: radio,
            selected: radio.id == activeRadioId,
            onTap: () => onSelect(radio.id),
            onLongPress: () => onEditRadio(radio),
          );
        },
      ),
    );
  }
}

class _RadioCard extends StatelessWidget {
  const _RadioCard({
    required this.radio,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final RadioStation radio;
  final bool selected;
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
        width: RadioCarousel.cardWidth,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: selected ? colors.accentSoft : colors.surface,
          border: Border.all(
            color: selected ? colors.accent : colors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                MediaArtThumb(
                  art: radio.art,
                  imagePath: radio.imagePath,
                  size: 26,
                  highlighted: selected,
                ),
                const Spacer(),
                if (selected)
                  Icon(
                    Icons.volume_up_rounded,
                    size: 15,
                    color: colors.accent,
                  ),
              ],
            ),
            const Spacer(),
            Text(
              radio.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.15,
                fontWeight: FontWeight.w600,
                color: selected ? colors.highlightText : colors.body,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${radio.tracks.length} ${radio.tracks.length == 1 ? 'pista' : 'pistas'}',
              style: TextStyle(
                fontSize: 10.5,
                color: colors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewRadioCard extends StatelessWidget {
  const _NewRadioCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SizedBox(
      width: 96,
      child: Material(
        color: colors.surfaceAlt,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: colors.borderStrong,
                style: BorderStyle.solid,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_rounded,
                  color: colors.accent,
                  size: 26,
                ),
                const SizedBox(height: 6),
                Text(
                  'Nueva\nradio',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.2,
                    color: colors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
