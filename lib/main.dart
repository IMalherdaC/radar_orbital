import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'services/notification_service.dart';

/// Chaves globais: permitem navegar e mostrar SnackBars a partir de
/// eventos que não vêm de um widget (ex.: toque em uma notificação push).
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> rootMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1) Conecta o app ao projeto Firebase (dados gerados pelo flutterfire).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // 2) Registra o handler de push em segundo plano ANTES do runApp().
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  runApp(const RadarOrbitalApp());

  // 3) Permissões, canal, token e listeners do FCM (sem travar a 1ª tela).
  unawaited(NotificationService.instance.init());
}

/// Paleta do tema espacial escuro (alto contraste).
class SpaceColors {
  static const Color night = Color(0xFF0B1020); // fundo azul-noite
  static const Color card = Color(0xFF151C33); // cards
  static const Color cyan = Color(0xFF4DD9F0); // destaque principal
  static const Color amber = Color(0xFFFFC857); // destaque secundário
  static const Color text = Color(0xFFEAF0FF); // texto claro
  static const Color muted = Color(0xFFB4BEDA); // texto secundário
}

ThemeData buildSpaceTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: SpaceColors.cyan,
        brightness: Brightness.dark,
      ).copyWith(
        primary: SpaceColors.cyan,
        onPrimary: SpaceColors.night,
        secondary: SpaceColors.amber,
        onSecondary: SpaceColors.night,
        surface: SpaceColors.night,
        onSurface: SpaceColors.text,
        onSurfaceVariant: SpaceColors.muted,
        surfaceContainer: SpaceColors.card,
        surfaceContainerHigh: const Color(0xFF1C2542),
        surfaceContainerHighest: const Color(0xFF232D4F),
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: SpaceColors.night,
    appBarTheme: const AppBarTheme(
      backgroundColor: SpaceColors.night,
      foregroundColor: SpaceColors.text,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: SpaceColors.text,
      ),
    ),
    cardTheme: CardThemeData(
      color: SpaceColors.card,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFF26304F)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: SpaceColors.card,
      indicatorColor: SpaceColors.cyan.withValues(alpha: 0.25),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontWeight: FontWeight.w600, color: SpaceColors.text),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: SpaceColors.card,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF34406A)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SpaceColors.cyan, width: 2),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Color(0xFF232D4F),
      contentTextStyle: TextStyle(color: SpaceColors.text, fontSize: 15),
      actionTextColor: SpaceColors.amber,
    ),
    dialogTheme: const DialogThemeData(backgroundColor: SpaceColors.card),
  );
}

class RadarOrbitalApp extends StatelessWidget {
  const RadarOrbitalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Radar Orbital',
      debugShowCheckedModeBanner: false,
      navigatorKey: rootNavigatorKey,
      scaffoldMessengerKey: rootMessengerKey,
      theme: buildSpaceTheme(),
      home: const AuthGate(),
    );
  }
}

/// Decide a primeira tela observando FirebaseAuth.authStateChanges():
/// - usuário logado ............ HomeShell (com o diário liberado)
/// - visitante ("sem conta") ... HomeShell (diário bloqueado)
/// - ninguém ainda ............. AuthScreen
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final StreamSubscription<User?> _sub;
  User? _user;
  bool _ready = false;
  bool _guestMode = false;

  @override
  void initState() {
    super.initState();
    _sub = FirebaseAuth.instance.authStateChanges().listen((user) {
      setState(() {
        // Depois de um logout o app continua aberto como visitante,
        // mostrando o diário bloqueado.
        if (_user != null && user == null) _guestMode = true;
        _user = user;
        _ready = true;
      });
    });
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_user == null && !_guestMode) {
      return AuthScreen(
        onContinueAsGuest: () => setState(() => _guestMode = true),
      );
    }
    return HomeShell(user: _user);
  }
}
