/// КЛЮЧЕЙ В ГИТЕ НЕТ!
///
/// GitHub Actions передаёт реальные ключи при сборке APK через --dart-define
/// из Settings -> Secrets and variables -> Actions (см. .github/workflows/build.yml).
/// Без них константы равны пустой строке, и приложение вежливо сообщает,
/// что ключи не настроены.
class Secrets {
  static const String openRouterKey = String.fromEnvironment('OPENROUTER_API_KEY');

  static const String groqKey = String.fromEnvironment('GROQ_API_KEY');

  // --- РЕАЛЬНАЯ ОТПРАВКА ПОЧТЫ (EmailJS — бесплатный, без своего сервера) ---
  // Все три значения зашиваются GitHub Actions из Secrets при сборке релиза.
  // В репозитории их нет. Для локальной debug-сборки можно подставить
  // значения через: flutter run --dart-define=EMAILJS_PUBLIC_KEY=... и т.д.
  static const String emailjsPublicKey = String.fromEnvironment('EMAILJS_PUBLIC_KEY');
  static const String emailjsServiceId = String.fromEnvironment('EMAILJS_SERVICE_ID');
  static const String emailjsTemplateId = String.fromEnvironment('EMAILJS_TEMPLATE_ID');

  /// true — если почтовый сервис настроен (в релизном APK).
  static bool get emailConfigured =>
      emailjsPublicKey.isNotEmpty &&
      emailjsServiceId.isNotEmpty &&
      emailjsTemplateId.isNotEmpty;
}
