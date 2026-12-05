import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class ChatMessage {
  final String role; // user / assistant
  final String text;
  final int ts;
  ChatMessage({required this.role, required this.text, required this.ts});

  Map<String, dynamic> toJson() => {'role': role, 'text': text, 'ts': ts};
  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        role: j['role'] as String,
        text: j['text'] as String,
        ts: (j['ts'] as num?)?.toInt() ?? 0,
      );
}

class Chat {
  final String id;
  String title;
  List<ChatMessage> messages;
  int updatedAt;

  Chat({
    required this.id,
    required this.title,
    required this.messages,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'updatedAt': updatedAt,
        'messages': messages.map((m) => m.toJson()).toList(),
      };

  factory Chat.fromJson(Map<String, dynamic> j) => Chat(
        id: j['id'] as String,
        title: j['title'] as String? ?? 'Чат',
        updatedAt: (j['updatedAt'] as num?)?.toInt() ?? 0,
        messages: ((j['messages'] as List?) ?? [])
            .map((m) => ChatMessage.fromJson(m as Map<String, dynamic>))
            .toList(),
      );
}

/// Локальное хранилище чатов (SharedPreferences, JSON).
class ChatStore {
  static const _key = 'chats_v1';
  static const _uuid = Uuid();

  static Future<List<Chat>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      final chats = list
          .map((e) => Chat.fromJson(e as Map<String, dynamic>))
          .toList();
      chats.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return chats;
    } catch (_) {
      return [];
    }
  }

  static Future<void> _saveAll(List<Chat> chats) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(chats.map((c) => c.toJson()).toList()),
    );
  }

  static Future<Chat> create([String title = 'Новый чат']) async {
    final chats = await loadAll();
    final chat = Chat(
      id: _uuid.v4(),
      title: title,
      messages: [],
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    chats.insert(0, chat);
    await _saveAll(chats);
    return chat;
  }

  static Future<Chat?> getById(String id) async {
    final chats = await loadAll();
    for (final c in chats) {
      if (c.id == id) return c;
    }
    return null;
  }

  static Future<void> upsert(Chat chat) async {
    final chats = await loadAll();
    chat.updatedAt = DateTime.now().millisecondsSinceEpoch;
    final i = chats.indexWhere((c) => c.id == chat.id);
    if (i >= 0) {
      chats[i] = chat;
    } else {
      chats.insert(0, chat);
    }
    await _saveAll(chats);
  }

  static Future<void> delete(String id) async {
    final chats = await loadAll();
    chats.removeWhere((c) => c.id == id);
    await _saveAll(chats);
  }
}
