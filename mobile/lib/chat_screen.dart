import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'chat_provider.dart';

class ChatScreen extends StatelessWidget {
  final Map<String, dynamic>? conversation;
  final String role;

  const ChatScreen({
    super.key,
    this.conversation,
    this.role = 'assistant',
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ChatProvider(conversation: conversation, role: role),
      child: const _ChatView(),
    );
  }
}

class _ChatView extends StatefulWidget {
  const _ChatView();

  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scroll.hasClients) {
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    }
  }

  Future<void> _send(ChatProvider chat) async {
    final text = _controller.text.trim();
    if (text.isEmpty || chat.isLoading) return;

    final ok = await chat.send(text);

    // Поле очищается только после успешной отправки
    if (ok && mounted && _controller.text.trim() == text) {
      _controller.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Мой AI-помощник'),
        backgroundColor: const Color(0xFF19182B),
      ),
      body: Column(
        children: [
          Expanded(child: _buildMessages(chat)),
          _buildStatusBanner(chat),
          _buildInput(chat),
        ],
      ),
    );
  }

  Widget _buildMessages(ChatProvider chat) {
    if (chat.messages.isEmpty) {
      return const Center(
        child: Text(
          'Привет! Чем я могу тебе помочь?',
          style: TextStyle(fontSize: 18, color: Colors.white70),
        ),
      );
    }

    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.all(16),
      itemCount: chat.messages.length,
      itemBuilder: (context, index) {
        final message = chat.messages[index];
        final isUser = message['sender'] == 'user';

        if (!isUser && message['text']!.isEmpty && chat.isLoading) {
          return const Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: EdgeInsets.all(12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFB69CFF),
                    ),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'AI печатает...',
                    style: TextStyle(color: Colors.white60),
                  ),
                ],
              ),
            ),
          );
        }

        return Align(
          alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            constraints: const BoxConstraints(maxWidth: 280),
            decoration: BoxDecoration(
              color:
                  isUser ? const Color(0xFF8B5CF6) : const Color(0xFF29283D),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(message['text']!),
                const SizedBox(height: 6),
                Text(
                  DateFormat('HH:mm').format(DateTime.parse(message['time']!)),
                  style: const TextStyle(fontSize: 10, color: Colors.white60),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusBanner(ChatProvider chat) {
    if (!chat.hasError) return const SizedBox.shrink();

    final IconData icon;
    final Color color;
    switch (chat.status) {
      case ChatStatus.offline:
        icon = Icons.wifi_off;
        color = Colors.orange;
      case ChatStatus.timeout:
        icon = Icons.timer_off;
        color = Colors.amber;
      default:
        icon = Icons.error_outline;
        color = Colors.redAccent;
    }

    return Container(
      width: double.infinity,
      color: color.withOpacity(0.15),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              chat.errorText ?? 'Произошла ошибка',
              style: const TextStyle(color: Colors.white),
            ),
          ),
          TextButton(
            onPressed: chat.isLoading ? null : () => chat.retry(),
            child: const Text('Повторить'),
          ),
        ],
      ),
    );
  }

  Widget _buildInput(ChatProvider chat) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: 'Напишите сообщение...',
                filled: true,
                fillColor: const Color(0xFF25243A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (_) => _send(chat),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: chat.isLoading ? null : () => _send(chat),
            icon: const Icon(Icons.send),
            color: const Color(0xFFB69CFF),
          ),
        ],
      ),
    );
  }
}