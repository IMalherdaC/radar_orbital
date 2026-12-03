import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../firebase_options.dart';

/// Handler de mensagens com o app em SEGUNDO PLANO ou FECHADO.
/// Precisa ser uma função top-level marcada com @pragma('vm:entry-point')
/// para que o Android consiga executá-la em um isolate separado.
/// Ele é registrado no main.dart ANTES do runApp().
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('[FCM] Mensagem em segundo plano: ${message.notification?.body}');
  // A notificação em si é exibida automaticamente pelo Android (canal padrão
  // definido no AndroidManifest.xml).
}

/// Evento disparado quando o usuário TOCA em uma notificação.
class PushOpenEvent {
  PushOpenEvent(this.message);
  final String message;
}

/// Centraliza Firebase Cloud Messaging + notificações locais.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const String channelId = 'radar_orbital_channel';
  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    channelId,
    'Radar Orbital',
    description: 'Lembretes das descobertas do seu diário espacial.',
    importance: Importance.high,
  );

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  /// Token FCM atual (null enquanto não for obtido).
  final ValueNotifier<String?> token = ValueNotifier<String?>(null);

  /// Situação da permissão de notificações, em texto para o diálogo.
  final ValueNotifier<String> permissionStatus = ValueNotifier<String>(
    'Verificando...',
  );

  /// Última notificação tocada pelo usuário. A HomeShell escuta este valor
  /// para abrir a aba "Meu Diário" e mostrar um SnackBar.
  final ValueNotifier<PushOpenEvent?> openedMessage =
      ValueNotifier<PushOpenEvent?>(null);

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    // 1) Notificações locais: usadas para mostrar o banner com o app ABERTO
    //    (em primeiro plano o Android não exibe o push sozinho).
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_radar'),
      ),
      onDidReceiveNotificationResponse: (response) {
        _emitOpened(response.payload);
      },
    );

    // 2) Cria o canal "radar_orbital_channel" com importância ALTA (banner).
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    // 3) App ABERTO (primeiro plano): mostramos o banner manualmente.
    FirebaseMessaging.onMessage.listen(_showForegroundNotification);

    // 4) App em SEGUNDO PLANO e o usuário toca na notificação.
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _emitOpened(_textOf(message));
    });

    // 5) App FECHADO e aberto pelo toque na notificação do FCM.
    //    (feito antes da permissão/token para a navegação ser imediata)
    final initial = await _messaging.getInitialMessage();
    if (initial != null) {
      _emitOpened(_textOf(initial));
    } else {
      // 6) App FECHADO e aberto pelo toque em um banner LOCAL (aquele
      //    exibido no passo 3 enquanto o app estava aberto).
      final launch = await _local.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _emitOpened(launch!.notificationResponse?.payload);
      }
    }

    // 7) Pede permissão. No Android 13+ isto abre o diálogo do sistema
    //    referente à permissão POST_NOTIFICATIONS declarada no manifest.
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    permissionStatus.value = switch (settings.authorizationStatus) {
      AuthorizationStatus.authorized => 'Permitidas',
      AuthorizationStatus.provisional => 'Provisórias',
      AuthorizationStatus.denied => 'Negadas pelo usuário',
      AuthorizationStatus.deniedPermanently =>
        'Negadas permanentemente (libere nas configurações do Android)',
      AuthorizationStatus.notDetermined => 'Não definidas',
    };

    // 8) Token FCM: identifica ESTE aparelho para envios de teste.
    //    Vai apenas para o console (debugPrint), nunca aberto na tela.
    await refreshToken();
    // ignore: deprecated_member_use (ver comentário em refreshToken)
    _messaging.onTokenRefresh.listen((novo) {
      token.value = novo;
      debugPrint('[FCM] Token atualizado: $novo');
    });
  }

  Future<void> refreshToken() async {
    try {
      // Usamos getToken() de propósito: o "Enviar mensagem de teste" do
      // Firebase Console pede o TOKEN DE REGISTRO FCM. A API nova
      // (register/onRegistered) devolve outro identificador (FID).
      // ignore: deprecated_member_use
      final novo = await _messaging.getToken();
      token.value = novo;
      debugPrint('[FCM] Token deste dispositivo: $novo');
    } catch (e) {
      debugPrint('[FCM] Não foi possível obter o token: $e');
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    await _local.show(
      id: notification.hashCode,
      title: notification.title ?? 'Radar Orbital',
      body: notification.body,
      payload: _textOf(message),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@drawable/ic_stat_radar',
          color: const Color(0xFF4DD9F0),
        ),
      ),
    );
  }

  String _textOf(RemoteMessage message) =>
      message.notification?.body ??
      message.data['body']?.toString() ??
      'Notificação do Radar Orbital recebida.';

  void _emitOpened(String? text) {
    final msg = (text == null || text.isEmpty)
        ? 'Notificação do Radar Orbital recebida.'
        : text;
    debugPrint('[FCM] App aberto pela notificação: $msg');
    openedMessage.value = PushOpenEvent(msg);
  }

  /// Mostra só o começo e o fim do token, para não expô-lo em gravações.
  static String mask(String token) {
    if (token.length <= 16) return '••••••••';
    return '${token.substring(0, 8)}••••••••••••${token.substring(token.length - 6)}';
  }
}
