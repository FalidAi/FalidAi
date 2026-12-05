/// КЛЮЧЕЙ В ГИТЕ НЕТ!
///
/// GitHub Actions передаёт реальные ключи при сборке APK через --dart-define
/// из Settings -> Secrets and variables -> Actions (см. .github/workflows/build.yml).
/// Без них константы равны пустой строке, и приложение вежливо сообщает,
/// что ключи не настроены.
class Secrets {
  static const String openRouterKey = String.fromEnvironment('OPENROUTER_API_KEY');

  static const String groqKey = String.fromEnvironment('GROQ_API_KEY');

  // Почта для отправки кодов подтверждения (Mailgun private key)
  static const String smtpPassword = String.fromEnvironment('SMTP_PASSWORD');
}
