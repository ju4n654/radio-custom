/// Íconos que puede llevar una radio o una pista.
///
/// La app también acepta una imagen propia; [MediaArt] es el set predefinido
/// que se usa cuando no hay imagen.
enum MediaArt {
  music('Música'),
  guitar('Rock'),
  piano('Clásica'),
  mic('Micrófono'),
  news('Noticias'),
  podcast('Podcast'),
  club('Electrónica'),
  kids('Infantil'),
  heart('Romántica'),
  star('Favoritos'),
  vinyl('Vinilo'),
  headphones('Audífonos'),
  dj('DJ'),
  jazz('Jazz'),
  latin('Latino'),
  chill('Chill');

  const MediaArt(this.label);

  final String label;

  static MediaArt fromName(Object? value) {
    return MediaArt.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MediaArt.music,
    );
  }
}
