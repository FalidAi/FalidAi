import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/secrets.dart';
import '../utils/log.dart';

/// ИИ-мозг приложения.
/// Ключи НЕ хранятся в этом файле — они приходят из [Secrets]
/// (зашиваются GitHub Actions через --dart-define при сборке релиза).
class AiService {
  static const String _systemPrompt =
      "Ты — FalidAi, умный и дружелюбный ИИ-ассистент. "
      "Отвечай четко, структурировано и на языке пользователя.";

  /// Провайдеры в порядке приоритета. Первый упавший — переход ко второму.
  /// Каждый ключ продублирован (_2) — если основной лимит исчерпан,
  /// автоматически берётся запасной.
  static const List<_Provider> _providers = [
    _Provider(
      name: 'OpenRouter (Qwen 2.5 72B)',
      url: 'https://openrouter.ai/api/v1/chat/completions',
      model: 'qwen/qwen-2.5-72b-instruct:free',
      key: Secrets.openRouterKey,
    ),
    _Provider(
      name: 'OpenRouter #2 (Qwen 2.5 72B)',
      url: 'https://openrouter.ai/api/v1/chat/completions',
      model: 'qwen/qwen-2.5-72b-instruct:free',
      key: Secrets.openRouterKey2,
    ),
    _Provider(
      name: 'Groq (GPT-OSS 120B)',
      url: 'https://api.groq.com/openai/v1/chat/completions',
      model: 'openai/gpt-oss-120b',
      key: Secrets.groqKey,
    ),
    _Provider(
      name: 'Groq #2 (GPT-OSS 120B)',
      url: 'https://api.groq.com/openai/v1/chat/completions',
      model: 'openai/gpt-oss-120b',
      key: Secrets.groqKey2,
    ),
  ];

  static Future<String> getResponse(List<Map<String, String>> history) async {
    final messages = <Map<String, String>>[
      {"role": "system", "content": _systemPrompt},
      ...history,
    ];

    for (final p in _providers) {
      if (p.key.isEmpty) continue;
      try {
        final res = await http
            .post(
              Uri.parse(p.url),
              headers: {
                "Authorization": "Bearer ${p.key}",
                "Content-Type": "application/json",
              },
              body: jsonEncode({
                "model": p.model,
                "messages": messages,
                "temperature": 0.7,
              }),
            )
            .timeout(const Duration(seconds: 30));

        if (res.statusCode == 200) {
          final data = jsonDecode(utf8.decode(res.bodyBytes));
          final content = data["choices"][0]["message"]["content"];
          if (content is String && content.trim().isNotEmpty) {
            return content.trim();
          }
        } else {
          logDebug('[AiService] ${p.name} HTTP ${res.statusCode}: ${res.body}');
        }
      } catch (e) {
        logDebug('[AiService] ${p.name} error: $e');
      }
    }

    return "⚠️ Сервера сейчас перегружены или ключи не настроены. Попробуй позже.";
  }
}

class _Provider {
  final String name;
  final String url;
  final String model;
  final String key;

  const _Provider({
    required this.name,
    required this.url,
    required this.model,
    required this.key,
  });
}
