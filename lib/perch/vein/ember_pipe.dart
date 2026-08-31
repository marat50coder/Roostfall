import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'nest_box.dart';

const String kEmberChannelId = 'roost_ember_ch';
const String kEmberChannelName = 'Roostfall Alerts';
// Resource name only — `@drawable/` makes `show()` drop the tray entry
// on several WebView-plugin versions while the OS-rendered FCM
// notification still appears, so testers see "one of two".
const String _mark = 'ic_notification';

const AndroidNotificationChannel _emberChannel = AndroidNotificationChannel(
  kEmberChannelId,
  kEmberChannelName,
  description: 'News and offers from Roostfall',
  importance: Importance.max,
  playSound: true,
  enableVibration: true,
  showBadge: true,
);

@pragma('vm:entry-point')
Future<void> emberBgHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}
  if (message.notification != null) return;
  await _flashLocal(message);
}

int _traySlot(RemoteMessage message) {
  final String? mid = message.messageId;
  if (mid != null && mid.isNotEmpty) {
    return mid.hashCode & 0x7fffffff;
  }
  final DateTime? sent = message.sentTime;
  if (sent != null) {
    return sent.microsecondsSinceEpoch & 0x7fffffff;
  }
  return DateTime.now().microsecondsSinceEpoch & 0x7fffffff;
}

Future<void> _paintTray(
  FlutterLocalNotificationsPlugin tray,
  RemoteMessage message,
) async {
  final RemoteNotification? n = message.notification;
  final String title = (n?.title ??
          message.data['title']?.toString() ??
          message.data['Title']?.toString() ??
          '')
      .trim();
  final String body = (n?.body ??
          message.data['body']?.toString() ??
          message.data['Body']?.toString() ??
          '')
      .trim();
  if (title.isEmpty && body.isEmpty) return;

  try {
    await tray.show(
      _traySlot(message),
      title.isEmpty ? 'Roostfall' : title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          kEmberChannelId,
          kEmberChannelName,
          channelDescription: 'News and offers from Roostfall',
          importance: Importance.max,
          priority: Priority.max,
          icon: _mark,
          playSound: true,
          enableVibration: true,
        ),
      ),
      payload: message.data.isNotEmpty ? jsonEncode(message.data) : null,
    );
  } catch (_) {}
}

Future<void> _flashLocal(RemoteMessage message) async {
  final FlutterLocalNotificationsPlugin local =
      FlutterLocalNotificationsPlugin();
  const AndroidInitializationSettings android =
      AndroidInitializationSettings(_mark);
  await local.initialize(const InitializationSettings(android: android));
  await local
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(_emberChannel);
  await _paintTray(local, message);
}

class EmberPipe {
  EmberPipe(this._nest);

  final NestBox _nest;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  FirebaseMessaging? _bus;
  String? _token;
  bool _lit = false;

  void Function(String href)? onWarmHref;
  void Function(String token)? onTokenShift;

  String? get token => _token;

  Future<void> light() async {
    if (_lit) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _bus = FirebaseMessaging.instance;
      await _bus!.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      await _prepLocal();

      _token = await _bus!.getToken();
      _bus!.onTokenRefresh.listen((String t) {
        _token = t;
        onTokenShift?.call(t);
      });

      FirebaseMessaging.onMessage.listen(_onFront);
      FirebaseMessaging.onMessageOpenedApp.listen(_onWarm);

      final RemoteMessage? initial = await _bus!.getInitialMessage();
      if (initial != null) _onFrost(initial);

      _lit = true;
    } catch (_) {}
  }

  Future<void> _prepLocal() async {
    const AndroidInitializationSettings android =
        AndroidInitializationSettings(_mark);
    const DarwinInitializationSettings ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _local.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (NotificationResponse r) {
        final String? payload = r.payload;
        if (payload == null || payload.isEmpty) return;
        try {
          final Map<String, dynamic> data =
              jsonDecode(payload) as Map<String, dynamic>;
          final String? href = data['url'] as String?;
          if (href != null && href.isNotEmpty) onWarmHref?.call(href);
        } catch (_) {}
      },
    );

    if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
          _local.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(_emberChannel);
    }
  }

  Future<bool> requestPush() async {
    if (_bus == null) return false;

    if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
          _local.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
    }

    final NotificationSettings settings = await _bus!.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    final AuthorizationStatus status = settings.authorizationStatus;
    final bool granted = status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional;
    await _nest.writePushGranted(granted);
    if (status == AuthorizationStatus.denied) {
      await _nest.writePushBlockedByOs();
    }
    if (granted) {
      _token = await _bus!.getToken();
    }
    return granted;
  }

  void _onFront(RemoteMessage message) {
    if (!Platform.isAndroid) return;
    // Re-using the already-armed plugin. A second `initialize()` here
    // cancels the previous tray entry, so only the last push survives.
    _paintTray(_local, message);
  }

  void _onFrost(RemoteMessage message) {
    final String? href = message.data['url'] as String?;
    if (href != null && href.isNotEmpty) {
      _nest.parkHref(href);
    }
  }

  void _onWarm(RemoteMessage message) {
    final String? href = message.data['url'] as String?;
    if (href != null && href.isNotEmpty) {
      onWarmHref?.call(href);
    }
  }
}
