import 'package:flutter/foundation.dart';

/// Логгирует сообщение только в debug/profile сборках.
/// В release APK вызов вырезается компилятором (tree-shaking),
/// поэтому служебные сообщения (и потенциальные ключи в них)
/// не попадают в релизный байткод, а `flutter analyze` не ругается.
void logDebug(Object? message) {
  if (kDebugMode) {
    // ignore: avoid_print
    print(message);
  }
}
