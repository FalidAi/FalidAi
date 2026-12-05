import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/chat_store.dart';
import '../theme.dart';
import '../widgets/gradient_bubbles.dart';
import 'chat_screen.dart';
import 'login_screen.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  List<Chat> _chats = [];
  String _search = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final chats = await ChatStore.loadAll();
    if (!mounted) return;
    setState(() {
      _chats = chats;
      _loading = false;
    });
  }

  Future<void> _newChat() async {
    final chat = await ChatStore.create();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChatScreen(chat: chat)),
    );
    _refresh();
  }

  Future<void> _openChat(Chat chat) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChatScreen(chat: chat)),
    );
    _refresh();
  }

  Future<void> _deleteChat(Chat chat) async {
    await ChatStore.delete(chat.id);
    _refresh();
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  String _preview(Chat c) {
    if (c.messages.isEmpty) return 'Нет сообщений';
    final last = c.messages.last;
    final prefix = last.role == 'user' ? 'Ты: ' : 'FalidAi: ';
    final text = last.text.replaceAll('\n', ' ');
    return text.length > 48 ? '$prefix${text.substring(0, 48)}…' : '$prefix$text';
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _chats
        .where((c) =>
            c.title.toLowerCase().contains(_search.toLowerCase()) ||
            c.messages.any((m) =>
                m.text.toLowerCase().contains(_search.toLowerCase())))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: AppColors.gradient,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withOpacity(0.4),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: const Icon(Icons.smart_toy,
                  size: 20, color: Colors.white),
            ),
            const SizedBox(width: 10),
            const Text('Мои чаты'),
            const Spacer(),
            const Text(
              'FalidAi',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.accentPink,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: AppColors.textSecondary),
            tooltip: 'Выйти',
            onPressed: _logout,
          ),
        ],
      ),
      body: Stack(
        children: [
          const GradientBubbles(),
          Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(
                hintText: 'Поиск по чатам...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.forum_outlined,
                                size: 64,
                                color:
                                    AppColors.textSecondary.withOpacity(0.4)),
                            const SizedBox(height: 12),
                            Text(
                              _search.isEmpty
                                  ? 'Пока нет чатов.\nНажми + чтобы начать общение с FalidAi'
                                  : 'Ничего не найдено',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (context, i) {
                          final c = filtered[i];
                          return Dismissible(
                            key: ValueKey(c.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 24),
                              decoration: BoxDecoration(
                                color: AppColors.error.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(Icons.delete_outline,
                                  color: AppColors.error),
                            ),
                            onDismissed: (_) => _deleteChat(c),
                            child: Material(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => _openChat(c),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 4),
                                  leading: Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      gradient: AppColors.gradient,
                                      borderRadius:
                                          BorderRadius.circular(14),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.accent
                                              .withOpacity(0.35),
                                          blurRadius: 10,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(Icons.bolt,
                                        color: Colors.white, size: 22),
                                  ),
                                  title: Text(
                                    c.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600),
                                  ),
                                  subtitle: Text(
                                    _preview(c),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: AppColors.textSecondary),
                                  ),
                                  trailing: const Icon(
                                      Icons.chevron_right,
                                      color: AppColors.textSecondary),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _newChat,
        icon: const Icon(Icons.add),
        label: const Text('Новый чат'),
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        elevation: 6,
      ),
    );
  }
}
