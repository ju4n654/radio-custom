import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'audio/radio_audio_handler.dart';
import 'audio/radio_engine.dart';
import 'pages/home_page.dart';
import 'services/radio_storage.dart';
import 'theme.dart';
import 'widgets/app_background.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Pantalla completa "edge-to-edge": el contenido (y el degradado) se dibuja
  // también detrás de las barras del sistema. Sin esto, en algunos teléfonos la
  // barra de navegación pinta un color plano y corta el degradado, y se ve una
  // costura horizontal.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
    ),
  );

  final supportDir = await getApplicationSupportDirectory();

  // `audio_service` mantiene vivo el reproductor al salir de la app y publica
  // la notificación con los controles. Debe inicializarse antes de usarlo.
  final handler = await AudioService.init(
    builder: RadioAudioHandler.new,
    config: AudioServiceConfig(
      androidNotificationChannelId: 'com.example.radio_custom.playback',
      androidNotificationChannelName: 'Reproducción de radio',
      androidNotificationIcon: 'drawable/ic_stat_radio',
      // Mantiene el servicio en primer plano al pausar, así al reanudar desde
      // la notificación no hay que reiniciar el servicio (Android 12+).
      androidStopForegroundOnPause: false,
      androidShowNotificationBadge: false,
    ),
  );

  final engine = RadioEngine(
    storage: RadioStorage(),
    supportDir: supportDir,
    audioHandler: handler,
  );
  await engine.init();

  runApp(RadioApp(engine: engine));
}

class RadioApp extends StatefulWidget {
  const RadioApp({super.key, required this.engine});

  final RadioEngine engine;

  @override
  State<RadioApp> createState() => _RadioAppState();
}

class _RadioAppState extends State<RadioApp> {
  RadioEngine get engine => widget.engine;

  @override
  void initState() {
    super.initState();
    engine.addListener(_onEngine);
  }

  void _onEngine() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    engine.removeListener(_onEngine);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeId = engine.themeId;

    return MaterialApp(
      title: 'Radio Custom',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(themeId),
      themeAnimationDuration: const Duration(milliseconds: 280),
      themeAnimationCurve: Curves.easeOut,
      builder: (context, child) => AppBackground(
        child: SafeArea(
          top: false,
          bottom: false,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
      home: HomePage(engine: engine),
    );
  }
}
