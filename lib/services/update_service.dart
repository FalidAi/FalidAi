import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../utils/log.dart';

/// Встроенное самообновление приложения.
///
/// При каждом запуске приложение проверяет свежий релиз/сборку на GitHub:
///  1. Спрашивает API GitHub, какой тег релиза последний (или какой
///     artifact CI-сборки есть) — там же лежит актуальный APK.
///  2. Если удалённая версия новее локальной ([currentVersion]) —
///     возвращает прямую ссылку на APK.
///  3. Пользователь нажимает «Обновить» — APK скачивается во временную
///     папку и открывается системный установщик (разрешение
///     REQUEST_INSTALL_PACKAGES уже в AndroidManifest.xml).
///
/// Никаких секретов здесь нет — только публичные URL GitHub.
class UpdateService {
  /// Заполни своим репозиторием: owner/repo
  static const String repo = String.fromEnvironment(
    'UPDATE_REPO',
    defaultValue: '', // пусто — автопроверка выключена
  );

  /// Тег релиза, на который смотрим ('latest' — последний релиз).
  static const String releaseTag = String.fromEnvironment(
    'UPDATE_TAG',
    defaultValue: 'latest',
  );

  /// Локальная версия приложения (из pubspec.yaml при сборке).
  static const String currentVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.1.0',
  );

  static final RegExp _tagVer = RegExp(r'(\d+)\.(\d+)\.(\d+)');

  /// Проверяет наличие обновления. Возвращает null, если обновление
  /// не найдено / репозиторий не настроен / нет сети.
  static Future<UpdateInfo?> checkForUpdate() async {
    if (repo.isEmpty || !Platform.isAndroid) return null;
    try {
      final Uri api = releaseTag == 'latest'
          ? Uri.parse('https://api.github.com/repos/$repo/releases/latest')
          : Uri.parse('https://api.github.com/repos/$repo/tags');

      final res = await http
          .get(api, headers: const {'Accept': 'application/vnd.github+json'})
          .timeout(const Duration(seconds: 15));

      if (res.statusCode != 200) return null;
      final data = jsonDecode(utf8.decode(res.bodyBytes));

      String? newestTag;
      String? apkUrl;

      if (releaseTag == 'latest' && data is Map) {
        newestTag = data['tag_name'] as String?;
        final assets = (data['assets'] as List?) ?? const [];
        for (final a in assets) {
          final name = (a['name'] as String?) ?? '';
          if (name.toLowerCase().endsWith('.apk')) {
            apkUrl = a['browser_download_url'] as String?;
            break;
          }
        }
      } else if (data is List && data.isNotEmpty) {
        newestTag = (data.first['name'] as String?)?.toString();
        // Для тега без релиза пробуем стандартный путь artifact CI
        apkUrl =
            'https://github.com/$repo/releases/download/$newestTag/app-release.apk';
      }

      if (newestTag == null || apkUrl == null) return null;
      if (!_isNewer(newestTag, currentVersion)) return null;

      return UpdateInfo(version: newestTag, apkUrl: apkUrl);
    } catch (e) {
      logDebug('[UpdateService] check error: $e');
      return null;
    }
  }

  static bool _isNewer(String remote, String local) {
    final rm = _tagVer.firstMatch(remote);
    final lm = _tagVer.firstMatch(local);
    if (rm == null || lm == null) return false;
    for (int i = 1; i <= 3; i++) {
      final a = int.parse(rm.group(i)!);
      final b = int.parse(lm.group(i)!);
      if (a != b) return a > b;
    }
    return false;
  }

  /// Скачивает APK во временную папку и открывает установщик Android.
  static Future<bool> downloadAndInstall(
    UpdateInfo info, {
    void Function(double done)? onProgress,
  }) async {
    try {
      final dir = Directory(
        '${Directory.systemTemp.path}/falid_update',
      );
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final file = File('${dir.path}/falidapp-${info.version}.apk');

      final request = http.Request('GET', Uri.parse(info.apkUrl));
      final stream = await request.send().timeout(
            const Duration(seconds: 30),
          );
      if (stream.statusCode != 200) return false;

      final total = stream.contentLength ?? 0;
      int got = 0;
      final sink = file.openWrite();
      await for (final chunk in stream.stream) {
        sink.add(chunk);
        got += chunk.length;
        if (total > 0 && onProgress != null) {
          onProgress(got / total);
        }
      }
      await sink.flush();
      await sink.close();

      // Открываем системный установщик через FileProvider-URI
      // (url_launcher умеет запускать intent content://…application/vnd.android.package-archive).
      final installed = await launchUrl(
        Uri.parse(
          'content://com.example.falidapp.fileprovider/updates/'
          '${Uri.encodeComponent(file.uri.pathSegments.last)}',
        ),
        mode: LaunchMode.externalApplication,
      );
      if (installed) return true;

      // Запасной вариант — просто открыть страницу релиза в браузере.
      return launchUrl(
        Uri.parse(info.apkUrl),
        mode: LaunchMode.externalApplication,
      );
    } catch (e) {
      logDebug('[UpdateService] install error: $e');
      return false;
    }
  }
}

class UpdateInfo {
  final String version;
  final String apkUrl;
  const UpdateInfo({required this.version, required this.apkUrl});
}

/// Не блокирует UI, если проверка упала — просто тихо игнорируем.
void safeFire(Future<void> Function() task) {
  unawaited(task().catchError((Object e) {
    if (kDebugMode) logDebug('[update] $e');
  }));
}
