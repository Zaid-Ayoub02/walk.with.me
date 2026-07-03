import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class NotificationPermissionService {
  static const _channel =
      MethodChannel('walk_with_me/notification_permission');

  const NotificationPermissionService._();

  static Future<bool> requestOnStartup() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return true;
    }

    try {
      return await _channel.invokeMethod<bool>('request') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static Future<void> showLocalNotification({
    required String title,
    required String body,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    try {
      await _channel.invokeMethod<void>('show', {
        'title': title,
        'body': body,
      });
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }
}
