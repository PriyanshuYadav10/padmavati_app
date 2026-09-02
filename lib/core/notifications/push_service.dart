import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../../features/whatsapp/domain/wa_conversation.dart';
import '../../features/whatsapp/presentation/providers/wa_providers.dart';
import '../../features/whatsapp/presentation/screens/chat_screen.dart';

/// Minimal background handler. For notification-payload messages Android shows
/// the notification itself, so this only needs to exist (and be an entry point).
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  // no-op: the system tray notification is shown automatically
}

/// Wires up Firebase Cloud Messaging + local notifications. Degrades to a
/// no-op if Firebase isn't configured yet (no google-services.json), so the
/// app still runs and relies on in-app polling.
class PushService {
  PushService(this._ref);

  final Ref _ref;
  final _local = FlutterLocalNotificationsPlugin();
  GlobalKey<NavigatorState>? _navKey;
  bool _ready = false;

  static const _channel = AndroidNotificationChannel(
    'wa_messages',
    'WhatsApp messages',
    description: 'New WhatsApp customer messages',
    importance: Importance.high,
  );

  Future<void> init(GlobalKey<NavigatorState> navKey) async {
    _navKey = navKey;
    try {
      await Firebase.initializeApp();
    } catch (e) {
      // Firebase not configured — skip push, keep the app working via polling.
      debugPrint('PushService: Firebase not initialised ($e). Push disabled.');
      return;
    }

    await _initLocalNotifications();

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission();
    FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);

    // Foreground messages → show a local notification.
    FirebaseMessaging.onMessage.listen(_showForeground);
    // Taps (from background) → open the chat.
    FirebaseMessaging.onMessageOpenedApp.listen((m) => _openChat(m.data));
    final initial = await messaging.getInitialMessage();
    if (initial != null) _openChat(initial.data);

    // Register this device's token with the backend.
    final token = await messaging.getToken();
    if (token != null) _registerToken(token);
    messaging.onTokenRefresh.listen(_registerToken);

    _ready = true;
  }

  bool get isReady => _ready;

  Future<void> _initLocalNotifications() async {
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _local.initialize(
      settings,
      onDidReceiveNotificationResponse: (resp) {
        final id = resp.payload;
        if (id != null && id.isNotEmpty) _openChat({'conversationId': id});
      },
    );
    await _local
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);
  }

  void _showForeground(RemoteMessage message) {
    // Refresh chat list so unread counts update immediately.
    _ref.read(conversationsProvider.notifier).refresh();

    final n = message.notification;
    final title = n?.title ?? message.data['title'] ?? 'New message';
    final body = n?.body ?? message.data['body'] ?? '';
    _local.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: message.data['conversationId']?.toString(),
    );
  }

  Future<void> _openChat(Map<String, dynamic> data) async {
    final raw = data['conversationId'];
    final id = raw is int ? raw : int.tryParse('$raw');
    final nav = _navKey?.currentState;
    if (id == null || nav == null) return;
    try {
      final convs = await _ref.read(waRepositoryProvider).getConversations();
      final conv = convs.firstWhere(
        (c) => c.id == id,
        orElse: () => WaConversation(id: id, waId: '${data['waId'] ?? ''}', name: ''),
      );
      nav.push(MaterialPageRoute(builder: (_) => ChatScreen(conversation: conv)));
    } catch (_) {
      // ignore navigation failures
    }
  }

  void _registerToken(String token) {
    _ref.read(waRepositoryProvider).registerDevice(token).catchError((_) {});
  }
}

final pushServiceProvider = Provider<PushService>((ref) => PushService(ref));
