# Radio Custom

Una app Flutter que convierte tu mÃºsica en **radios en tiempo real**: creÃ¡s radios,
cada una con sus propias pistas, y podÃ©s cambiar entre radios y pistas sin que se corte
nada. Cada pista puede tener su **Ã­cono** o una imagen propia.

## El problema que resuelve

La idea original era reproducir todas las pistas al mismo tiempo, pero eso gastarÃ­a
memoria, baterÃ­a y CPU: cada reproductor abierto consume recursos.

La soluciÃ³n es un **reloj Ãºnico**. La app guarda el instante en que saliÃ³ al aire
(`clockStart`). La posiciÃ³n dentro de cada canciÃ³n no se guarda ni se avanza con un
reproductor: se **calcula**.

```dart
posiciÃ³n = (ahora âˆ’ salidaAlAire) % duraciÃ³nDeLaPista
```

Ejemplo: la radio lleva **16 minutos** al aire. Una pista de 14 minutos va por el
**minuto 2** (`16 % 14 = 2`). Si otra dura 40 minutos, va por el minuto 16.

Consecuencias:

- Suena **una sola pista** a la vez â†’ un Ãºnico reproductor, gasto mÃ­nimo.
- Todas avanzan **en paralelo** con el mismo reloj, aunque tengan duraciones distintas.
- Al cambiar de pista entrÃ¡s por el punto exacto que irÃ­a sonando.
- Agregar una pista nueva **no la desfasa**: se suma al reloj que ya estÃ¡ corriendo.
- Si cerrÃ¡s la app y volvÃ©s una hora despuÃ©s, seguÃ­s en el minuto que corresponde.

## Radios, pistas e Ã­conos

- **TUS RADIOS**: un carrusel arriba muestra cada radio con su Ã­cono y su nombre.
  TocÃ¡s una tarjeta para cambiar de radio; el botÃ³n `+` crea una nueva.
- Mantener presionada una tarjeta (o el menÃº `â‹¯`) abre el editor para cambiar nombre e
  Ã­cono/imagen, o eliminar la radio.
- **PISTAS**: debajo, otro carrusel muestra el Ã­cono, la imagen y el nombre de cada pista
  de la radio. Se desliza con el dedo y se toca una tarjeta para sintonizarla. Mantenerla
  presionada abre su menÃº (renombrar, cambiar Ã­cono, reiniciar el reloj, quitar).
- Cada radio tiene **su propio carrusel** y sus pistas. Al volver a una radio, retoma la
  pista en la que estaba y sigue el reloj global.
- Cada pista puede llevar un **Ã­cono del set** (MÃºsica, Rock, ClÃ¡sica, MicrÃ³fono,
  Noticias, Podcast, ElectrÃ³nica, Infantil, RomÃ¡ntica, Favoritos, Vinilo, AudÃ­fonos, DJ,
  Jazz, Latino, Chill) o una **imagen de la galerÃ­a**, que tiene prioridad sobre el Ã­cono.
  Se elige al agregar la pista y se puede cambiar despuÃ©s desde su menÃº.

## CÃ³mo se usa

1. **Nueva radio** â†’ ponÃ© un nombre y elegÃ­ Ã­cono o imagen.
2. **Agregar pista** â†’ elegÃ­s archivos de audio del dispositivo o pegÃ¡s una URL
   (`mp3`, `m4a`, `aac`, `wav`, `ogg`, `opus`, `flac`, `m3u8` / streams), con su Ã­cono.
3. Tocás otra tarjeta del carrusel de pistas -> suena el **ruido de sintonía** y entra en el minuto que le
   corresponde segÃºn el reloj.
4. **Silenciar / Encender**: apaga el audio sin detener la emisiÃ³n. Al volver, te
   reengancha en el punto actual. Abrir el selector de archivos **no corta** el audio.
5. MenÃº de cada pista: cambiar nombre, cambiar Ã­cono o imagen, reiniciar la radio (todas
   vuelven al minuto 0 y siguen sincronizadas) o quitar la pista.

## Temas

La app trae tres temas, seleccionables desde **Ajustes ? Tema**:

| Tema | Paleta |
|---|---|
| **Oscuro** | Gris noche con ámbar de válvula. |
| **Claro** | Papel cálido con naranja quemado. |
| **Vice 80s** | Synthwave: morado profundo, celeste y cian pálido, rosa fuerte. |
| **LCD azul** | Pantalla del Motorola C115 en azul: fondo azul profundo, píxeles cian y líneas de pantalla. |
| **LCD verde** | Pantalla del Motorola C115 en verde reflectivo: fondo verde salvia claro, texto oscuro y líneas de pantalla. |
| **Rosa pastel** | Rosa, crema y blanco, con flores y corazones tenues de fondo. |

El tema se guarda en los ajustes y se aplica al instante (con una transición suave)

## Arranque aleatorio

En **Ajustes → Al iniciar** hay un interruptor para que, al abrir la app, el reloj
arranque en un minuto cualquiera de la pista activa, como si la radio ya estuviera
al aire. Al activarlo se puede usar **Sortear ahora** para probar el efecto sin
cerrar la app. El sorteo mueve el reloj global, así que cada pista queda en un punto
distinto pero coherente con su propia duración.
sin reiniciar la app. Todos los colores viven en una paleta semántica
(`AppColors`, un `ThemeExtension`), así que ningún widget tiene colores fijos:
la misma pantalla usa `surface`, `accent`, `muted`, etc., y cada tema los resuelve.
El tema 80s además agrega un degradado de fondo y un degradado neón en los botones
principales, y ajusta los iconos de la barra de estado para que se lean. Su paleta es
synthwave: morado profundo de base, celeste y cian pálido como contraste (estado "al
aire", ondas de audio) y rosa fuerte como acento.

## El sonido de cambio de pista

Al cambiar suena un "hiss" de radio con crepÃ­tidos y un zumbido grave, y la mÃºsica nueva
entra con un fundido mientras el ruido se retira. El ruido no es un archivo del proyecto:
se **sintetiza** una vez y se guarda en el almacenamiento interno de la app
(`StaticNoiseGenerator`, ~78 KB de WAV), asÃ­ funciona sin conexiÃ³n y sin permisos extra.

Desde **Ajustes â†’ Sonido** podÃ©s cambiar el volumen de la mÃºsica, activar o desactivar el
ruido, regular su volumen y la duraciÃ³n del barrido (0.3 â€“ 3 s), elegir un sonido propio y
escucharlo con el botÃ³n de reproducir.

## Estructura

```
lib/
  main.dart                       Arranque, almacenamiento y tema.
  theme.dart                      Paletas y ThemeData de los 3 temas.
  models/
    media_art.dart                Set de Ã­conos disponibles.
    station.dart                  Track y RadioStation + cÃ¡lculo de posiciÃ³n por reloj.
  services/radio_storage.dart     Persistencia de radios, pistas y ajustes.
  audio/
    radio_engine.dart             Motor: un reproductor + ruido + sincronizaciÃ³n.
    radio_audio_handler.dart      Servicio de fondo y notificación del sistema.
    static_noise.dart             Genera el WAV del ruido de sintonÃ­a.
  pages/
    home_page.dart                Carrusel de radios y carrusel de pistas.
    add_station_sheet.dart        Alta de pistas (archivos / URL) con Ã­cono.
    settings_page.dart            Ajustes: tema y sonido.
  widgets/
    radio_carousel.dart           Carrusel superior de radios.
    radio_editor_dialog.dart      Crear/editar radio (nombre + Ã­cono).
    art_picker_sheet.dart         Selector de Ã­cono o imagen.
    media_art_thumb.dart          Ãcono o imagen con fallback.
    track_carousel.dart           Carrusel de pistas con ícono y nombre.
    now_playing_card.dart         Tarjeta "al aire" con progreso en vivo.
    track_tile.dart               Fila de pista con onda animada.
    art_picker_sheet.dart         Selector de ícono o imagen.
test/station_test.dart            Pruebas del reloj y del modelo de radios.
tool/make_test_audio.dart         Genera WAVs de prueba (uso interno).
tool/make_icon.dart              Genera el ícono de la app en todas las densidades.
```

## Detalles de implementaciÃ³n

**Un solo reproductor.** `RadioEngine` mantiene un `AudioPlayer` para la mÃºsica y otro
para el ruido. El de mÃºsica sÃ³lo se carga con la pista sintonizada; las demÃ¡s no tienen
reproductor. El segundo suena Ãºnicamente durante el barrido de sintonÃ­a (se comprueba en
el dispositivo: 2 pistas de audio activas durante el cambio, 1 al terminar).

**Un solo reloj.** `clockStart` vive en el motor y se persiste aparte de las radios. Todas
las pistas de todas las radios se ubican con `(ahora âˆ’ clockStart) % duraciÃ³n`, asÃ­ que
comparten el mismo instante aunque se hayan agregado en momentos distintos.

**Repintado quirúrgico.** El reloj notifica sólo al bloque que muestra tiempos y progreso
(`ValueListenableBuilder`), no a toda la pÃ¡gina. La primera versiÃ³n reconstruÃ­a la lista
completa 4 veces por segundo y en modo debug eso alcanzaba para que Android cortara la app
por falta de respuesta (ANR, visible en el volcado como `Input dispatching timed out`).

**MediciÃ³n de duraciÃ³n sin fugas.** Medir la duraciÃ³n creando un `AudioPlayer` por pista
dejaba decenas de hilos de ExoPlayer acumulados (visibles en el mismo volcado de ANR). Ahora
se reutiliza un solo reproductor de sondeo.

**CorrecciÃ³n de deriva.** Cada 5 segundos se compara la posiciÃ³n real del reproductor con
la que marca el reloj; si difiere mÃ¡s de 1.5 s se corrige con un `seek`.

**Archivos estables.** El selector de Android entrega los archivos en una cachÃ© temporal
que el sistema puede vaciar. Por eso cada archivo se copia a
`<app support>/stations/<id>.<ext>`, las imÃ¡genes a `<app support>/art/`, y se reproduce
desde ahÃ­. Al eliminar una pista o radio se borran sus copias.

**Segundo plano.** El audio se reproduce en un servicio en primer plano
(`audio_service`), asÃ­ que **sigue sonando al salir de la app** con una notificaciÃ³n
que muestra la pista actual, su Ã­cono, la barra de progreso y controles de
anterior / pausa / siguiente. Los controles usan la misma lÃ³gica del reloj: "siguiente"
no adelanta la canciÃ³n, sintoniza la prÃ³xima pista de la radio en el punto que le
corresponde. Al volver a la app, la UI refleja lo que se haya cambiado desde la
notificaciÃ³n. Si el usuario mata la app (`force-stop`), Android detiene el servicio:
al reabrir se retoma el minuto que marca el reloj.

**La notificación sigue el tema.** `audio_service` no permite colorear la notificación en
Android, pero sí definir su imagen grande. Por eso la carátula se **dibuja** con la paleta
del tema activo (degradado del tema 80s, rosa en el tema pastel, verde en el LCD...) y el
ícono de la pista. Si hay una imagen propia, se usa esa. Al cambiar de tema se regenera
sin cortar el audio, así la notificación y la pantalla de bloqueo combinan con la app.

**Compatibilidad.** Los datos de versiones anteriores (una sola lista plana de emisoras, y
luego el formato con reloj por pista) se migran solos a una radio llamada "Mi radio".

## Ícono de la app

El ícono es una radio retro (dial, altavoz, perilla y antena) dibujada por código en
`tool/make_icon.dart`, así se puede regenerar sin archivos de diseño. Se generan:

```
android/app/src/main/res/mipmap-*/ic_launcher.png              ícono clásico
android/app/src/main/res/mipmap-*/ic_launcher_foreground.png     ícono adaptativo (Android 8+)
android/app/src/main/res/mipmap-*/ic_launcher_background.png     fondo del adaptativo
android/app/src/main/res/drawable-*/ic_stat_radio.png            ícono de la notificación
```
Para regenerarlo:

```
dart run tool/make_icon.dart
```

## Ejecutar

```bash
flutter pub get
flutter run
```

Verificaciones:

```bash
flutter analyze
flutter test
```
En Android el manifiesto ya declara `INTERNET`, `WAKE_LOCK`, `FOREGROUND_SERVICE` y
`FOREGROUND_SERVICE_MEDIA_PLAYBACK`, el `AudioService` (reproducción en segundo plano),
el `MediaButtonReceiver` (botones de auriculares) y `AudioServiceActivity` como actividad
principal. También habilita tráfico HTTP en claro para streams que no usan HTTPS.
