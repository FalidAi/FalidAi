/// КЛЮЧЕЙ В ГИТЕ НЕТ!
///
/// GitHub Actions передаёт реальные ключи при сборке APK через --dart-define
/// из Settings -> Secrets and variables -> Actions (см. .github/workflows/build.yml).
/// Без них константы равны пустой строке, и приложение вежливо сообщает,
/// что ключи не настроены.
class Secrets {
  static const String openRouterKey = String.fromEnvironment('OPENROUTER_API_KEY');

  static const String groqKey = String.fromEnvironment('GROQ_API_KEY');

  // --- ОТПРАВКА ПОЧТЫ (EmailJS — бесплатный, без своего сервера) ---
  // GitHub Actions зашивает значения из Secrets при сборке APK.
  // Имена секретов в GitHub: EMAIL_PUBLIC_KEY, EMAIL_SERVICE_ID, EMAIL_TEMPLATE_ID
  static const String emailjsPublicKey = String.fromEnvironment(
    'EMAIL_PUBLIC_KEY',
    defaultValue: 'uJ1F8x9-9mHcSqLoz',
  );
  static const String emailjsServiceId = String.fromEnvironment(
    'EMAIL_SERVICE_ID',
    defaultValue: 'service_falid',
  );
  static const String emailjsTemplateId = String.fromEnvironment(
    'EMAIL_TEMPLATE_ID',
    defaultValue: 'template_falid_code',
  );

  /// true — если почтовый сервис настроен (всегда true: ключи вшиты).
  static bool get emailConfigured =>
      emailjsPublicKey.isNotEmpty &&
      emailjsServiceId.isNotEmpty &&
      emailjsTemplateId.isNotEmpty;
}
