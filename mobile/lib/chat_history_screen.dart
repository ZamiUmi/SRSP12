
import 'package:flutter/material.dart';

import 'chat_screen.dart';
import 'chat_storage.dart';

class ChatHistoryScreen extends StatefulWidget {
  const ChatHistoryScreen({super.key});

  @override
  State<ChatHistoryScreen> createState() =>
      _ChatHistoryScreenState();
}

class _ChatHistoryScreenState extends State<ChatHistoryScreen> {
  List<Map<String, dynamic>> _chats = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadChats();
  }

  Future<void> _loadChats() async {
    final chats = await ChatStorage.getChats();

    if (!mounted) return;

    setState(() {
      _chats = chats;
      _isLoading = false;
    });
  }

  Future<void> _deleteChat(String id) async {
    await ChatStorage.deleteChat(id);
    await _loadChats();
  }

  Future<void> _openChat(Map<String, dynamic> chat) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(conversation: chat),
      ),
    );

    _loadChats();
  }

  void _createChat() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ChatScreen(),
      ),
    ).then((_) => _loadChats());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('История чатов'),
        backgroundColor: const Color(0xFF19182B),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createChat,
        backgroundColor: const Color(0xFF8B5CF6),
        child: const Icon(Icons.add),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _chats.isEmpty
              ? const Center(
                  child: Text(
                    'У вас пока нет сохранённых чатов',
                    style: TextStyle(color: Colors.white60),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _chats.length,
                  itemBuilder: (context, index) {
                    final chat = _chats[index];

                    final date = DateFormatHelper.format(
                      chat['createdAt'],
                    );

                    return Card(
                      color: const Color(0xFF25243A),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFF40316B),
                          child: Icon(
                            Icons.chat,
                            color: Color(0xFFB69CFF),
                          ),
                        ),
                        title: Text(
                          chat['title'] ?? 'Новый чат',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(date),
                        onTap: () => _openChat(chat),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                          onPressed: () => _deleteChat(chat['id']),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class DateFormatHelper {
  static String format(String date) {
    final parsedDate = DateTime.parse(date);

    final day = parsedDate.day.toString().padLeft(2, '0');
    final month = parsedDate.month.toString().padLeft(2, '0');
    final year = parsedDate.year;

    final hour = parsedDate.hour.toString().padLeft(2, '0');
    final minute = parsedDate.minute.toString().padLeft(2, '0');

    return '$day.$month.$year, $hour:$minute';
  }
}
