/// КЛЮЧЕЙ В ГИТЕ НЕТ!
///
/// Реальные ключи хранятся только в GitHub:
/// Settings -> Secrets and variables -> Actions.
/// GitHub Actions передаёт их при сборке APK через --dart-define
/// (см. .github/workflows/build.yml) и зашивает в байткод,
/// где они скрыты от обычного пользователя.
///
/// Имена секретов в GitHub должны быть ровно такие:
///   OPENROUTER_KEY, OPENROUTER_KEY_2,
///   GROQ_KEY, GROQ_KEY_2,
///   DATAEYES_KEY,
///   GEMINI_KEY_1, GEMINI_KEY_2,
///   CF_API_TOKEN, CF_ACCOUNT_ID,
///   EMAIL_SERVICE_ID, EMAIL_TEMPLATE_ID, EMAIL_PUBLIC_KEY
class Secrets {
  // --- НЕЙРОСЕТИ (текст) ---
  static const String openRouterKey =
      String.fromEnvironment('OPENROUTER_KEY');
  static const String openRouterKey2 =
      String.fromEnvironment('OPENROUTER_KEY_2');

  static const String groqKey = String.fromEnvironment('GROQ_KEY');
  static const String groqKey2 = String.fromEnvironment('GROQ_KEY_2');

  static const String dataeyesKey = String.fromEnvironment('DATAEYES_KEY');

  static const String geminiKey1 = String.fromEnvironment('GEMINI_KEY_1');
  static const String geminiKey2 = String.fromEnvironment('GEMINI_KEY_2');

  // --- ГЕНЕРАЦИЯ КАРТИНОК (Cloudflare Workers AI) ---
  static const String cfApiToken = String.fromEnvironment('CF_API_TOKEN');
  static const String cfAccountId = String.fromEnvironment('CF_ACCOUNT_ID');

  // --- ОТПРАВКА ПОЧТЫ (EmailJS — бесплатный, без своего сервера) ---
  static const String emailjsPublicKey = String.fromEnvironment(
    'EMAIL_PUBLIC_KEY',
  );
  static const String emailjsServiceId =
      String.fromEnvironment('EMAIL_SERVICE_ID');
  static const String emailjsTemplateId =
      String.fromEnvironment('EMAIL_TEMPLATE_ID');

  /// true — если почтовый сервис настроен (секреты попали в APK при сборке).
  static bool get emailConfigured =>
      emailjsPublicKey.isNotEmpty &&
      emailjsServiceId.isNotEmpty &&
      emailjsTemplateId.isNotEmpty;
}
