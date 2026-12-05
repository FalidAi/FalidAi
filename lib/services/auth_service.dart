import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/secrets.dart';
import '../utils/log.dart';

class AuthResult {
  final bool ok;
  final String message;
  const AuthResult(this.ok, [this.message = '']);
}

/// Локальная авторизация с регистрацией по email.
/// Код подтверждения реально отправляется на почту через EmailJS REST API.
/// Ключи приходят из Secrets (зашиваются при сборке) — в репозитории их нет.
class AuthService {
  static final Random _rnd = Random();

  static String _hash(String s) =>
      base64.encode(utf8.encode('falid::${s.hashCode}::$s'));

  /// Регистрирует пользователя и отправляет 4-значный код на email.
  static Future<AuthResult> registerUser(
    String email,
    String name,
    String phone,
    String password,
  ) async {
    email = email.trim().toLowerCase();
    if (name.trim().isEmpty) return const AuthResult(false, 'Введите имя');
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return const AuthResult(false, 'Некорректный email');
    }
    if (password.length < 6) {
      return const AuthResult(false, 'Пароль минимум 6 символов');
    }

    final prefs = await SharedPreferences.getInstance();
    final users = _loadUsers(prefs);
    if (users.containsKey(email)) {
      return const AuthResult(false, 'Такой email уже зарегистрирован');
    }

    final code = (1000 + _rnd.nextInt(9000)).toString();
    await prefs.setString('pending_email', email);
    await prefs.setString('pending_name', name.trim());
    await prefs.setString('pending_phone', phone.trim());
    await prefs.setString('pending_pass', _hash(password));
    await prefs.setString('pending_code', code);
    await prefs.setInt('pending_ts', DateTime.now().millisecondsSinceEpoch);

    final sent = await _sendEmailCode(email, code, name.trim());
    if (!sent) {
      // Письмо не ушло (почта ещё не настроена / нет интернета).
      return const AuthResult(
        false,
        'Не удалось отправить код на почту. Проверь интернет или настрой '
        'почтовый сервис (EmailJS) в сборке.',
      );
    }
    logDebug('[AuthService] CODE for $email: $code');
    return AuthResult(true, 'Код отправлен на почту ($email)');
  }

  /// Повторная отправка кода (не чаще раза в 30 секунд).
  static Future<AuthResult> resendCode() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString('pending_email');
    final code = prefs.getString('pending_code');
    final ts = prefs.getInt('pending_ts') ?? 0;
    if (email == null || code == null) {
      return const AuthResult(false, 'Сначала заполни форму регистрации');
    }
    final age = DateTime.now().millisecondsSinceEpoch - ts;
    if (age < 30000) {
      return AuthResult(false, 'Подожди ${(30000 - age) ~/ 1000} сек.');
    }
    await prefs.setInt('pending_ts', DateTime.now().millisecondsSinceEpoch);
    final sent = await _sendEmailCode(
        email, code, prefs.getString('pending_name') ?? 'User');
    if (!sent) {
      return const AuthResult(false,
          'Не удалось отправить письмо. Проверь интернет.');
    }
    return AuthResult(true, 'Код отправлен повторно на $email');
  }

  /// Проверяет код из письма и завершает регистрацию.
  static Future<AuthResult> verifyCode(String code) async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString('pending_email');
    final saved = prefs.getString('pending_code');
    if (email == null || saved == null) {
      return const AuthResult(false, 'Заявка не найдена');
    }
    final ts = prefs.getInt('pending_ts') ?? 0;
    if (DateTime.now().millisecondsSinceEpoch - ts > 15 * 60 * 1000) {
      return const AuthResult(false, 'Код истёк, запроси новый');
    }
    if (code.trim() != saved) {
      return const AuthResult(false, 'Неверный код!');
    }

    // Активируем аккаунт
    final users = _loadUsers(prefs);
    users[email] = {
      "name": prefs.getString('pending_name') ?? 'User',
      "phone": prefs.getString('pending_phone') ?? '',
      "pass": prefs.getString('pending_pass') ?? '',
    };
    await prefs.setString('users', jsonEncode(users));
    await prefs.setBool('is_logged_in', true);
    await prefs.setString('user_email', email);
    await prefs.setString('user_name', users[email]!["name"]!);
    return const AuthResult(true, 'Добро пожаловать!');
  }

  /// Вход существующего пользователя.
  static Future<AuthResult> login(String email, String password) async {
    email = email.trim().toLowerCase();
    final prefs = await SharedPreferences.getInstance();
    final users = _loadUsers(prefs);
    final u = users[email];
    if (u == null || u["pass"] != _hash(password)) {
      return const AuthResult(false, 'Неверный email или пароль');
    }
    await prefs.setBool('is_logged_in', true);
    await prefs.setString('user_email', email);
    await prefs.setString('user_name', u["name"] ?? 'User');
    return const AuthResult(true);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_logged_in', false);
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('is_logged_in') ?? false;
  }

  static Map<String, Map<String, String>> _loadUsers(SharedPreferences prefs) {
    final raw = prefs.getString('users');
    if (raw == null) return {};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map((k, v) =>
          MapEntry(k, (v as Map).cast<String, String>()));
    } catch (_) {
      return {};
    }
  }

  /// РЕАЛЬНАЯ отправка письма с кодом через EmailJS (emailjs.com).
  /// Бесплатный тариф: 200 писем/мес, свой сервер не нужен.
  /// Параметры берутся из Secrets (зашиваются GitHub Actions при сборке),
  /// в репозитории их нет.
  ///
  /// Настройка (один раз, ~5 минут):
  ///  1. Зарегистрируйся на https://www.emailjs.com и добавь Gmail-аккаунт
  ///     (Service ID, например service_gmail).
  ///  2. Создай шаблон письма с переменными {{to_email}}, {{user_name}},
  ///     {{code}} (Template ID, например template_code).
  ///  3. Скопию Public Key (Account -> General).
  ///  4. В GitHub: Settings -> Secrets -> Actions добавь EMAILJS_PUBLIC_KEY,
  ///     EMAILJS_SERVICE_ID, EMAILJS_TEMPLATE_ID — Actions зашьёт их в APK.
  static Future<bool> _sendEmailCode(String to, String code, String name) async {
    if (!Secrets.emailConfigured) return false;
    try {
      final res = await http
          .post(
            Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'service_id': Secrets.emailjsServiceId,
              'template_id': Secrets.emailjsTemplateId,
              'user_id': Secrets.emailjsPublicKey,
              'template_params': {
                'to_email': to,
                'user_name': name,
                'code': code,
              },
            }),
          )
          .timeout(const Duration(seconds: 15));
      return res.statusCode == 200;
    } catch (e) {
      logDebug('[AuthService] mail send error: $e');
      return false;
    }
  }
}
