import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/secrets.dart';

class AuthResult {
  final bool ok;
  final String message;
  const AuthResult(this.ok, [this.message = '']);
}

/// Локальная авторизация с регистрацией по email.
/// Код подтверждения отправляется на почту через SMTP-релей
/// (Mailgun / SendGrid REST API). SMTP-ключ приходит из Secrets —
/// в репозитории его нет.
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

    final sent = await _sendEmailCode(email, code);
    if (!sent) {
      // Fallback для отладки без почты: код виден в debug-консоли
      print('[AuthService] DEMO CODE for $email: $code');
      return AuthResult(
        true,
        'SMTP не настроен. Демо-код для проверки: $code',
      );
    }
    return const AuthResult(true, 'Код отправлен на почту');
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
    final sent = await _sendEmailCode(email, code);
    return sent
        ? const AuthResult(true, 'Код отправлен повторно')
        : AuthResult(true, 'Демо-код: $code');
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

  /// Отправка письма с кодом через Mailgun REST API.
  /// Ключ берётся из Secrets (зашивается при сборке), в гите его нет.
  static Future<bool> _sendEmailCode(String to, String code) async {
    final key = Secrets.smtpPassword; // сюда можно положить Mailgun private key
    if (key.isEmpty) return false;
    try {
      final res = await http
          .post(
            Uri.parse('https://api.mailgun.net/v3/mail.example.com/messages'),
            headers: {
              'Authorization':
                  'Basic ${base64.encode(utf8.encode('api:$key'))}',
            },
            body: {
              'from': 'FalidAi <noreply@mail.example.com>',
              'to': to,
              'subject': 'Код подтверждения FalidApp',
              'text': 'Твой код подтверждения: $code\n'
                  'Код действителен 15 минут. Никому его не сообщай.',
            },
          )
          .timeout(const Duration(seconds: 15));
      return res.statusCode == 200;
    } catch (e) {
      print('[AuthService] mail send error: $e');
      return false;
    }
  }
}
