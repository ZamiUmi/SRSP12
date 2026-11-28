import 'package:flutter/foundation.dart';

import 'api_service.dart';
import 'chat_storage.dart';

/// Состояния интерфейса из задания
enum ChatStatus { empty, success, loading, error, offline, timeout }

class ChatProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  final List<Map<String, String>> messages = [];

  late final String conversationId;
  late final DateTime createdAt;
  late final String _role;

  ChatStatus status = ChatStatus.empty;
  String? errorText;
  String? failedMessageText;
  bool _disposed = false;

  ChatProvider({Map<String, dynamic>? conversation, String role = 'assistant'}) {
    _role = (conversation?['role'] as String?) ?? role;

    if (conversation != null) {
      conversationId = conversation['id'] as String;
      createdAt = DateTime.parse(conversation['createdAt'] as String);
      messages.addAll(
        (conversation['messages'] as List).map(
          (m) => Map<String, String>.from(m as Map),
        ),
      );
    } else {
      conversationId = DateTime.now().microsecondsSinceEpoch.toString();
      createdAt = DateTime.now();
    }

    status = messages.isEmpty ? ChatStatus.empty : ChatStatus.success;

    if (conversation != null) _loadHistory();
  }

  bool get isLoading => status == ChatStatus.loading;
  bool get hasError =>
      status == ChatStatus.error ||
      status == ChatStatus.offline ||
      status == ChatStatus.timeout;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Возвращает true, если ответ получен успешно
  Future<bool> send(String text, {bool isRetry = false}) async {
    final msg = text.trim();
    if (msg.isEmpty || isLoading) return false; // запрет повторной отправки

    final aiMessage = {
      'text': '',
      'sender': 'ai',
      'time': DateTime.now().toIso8601String(),
    };

    if (!isRetry) {
      messages.add({
        'text': msg,
        'sender': 'user',
        'time': DateTime.now().toIso8601String(),
      });
    }
    messages.add(aiMessage);
    status = ChatStatus.loading;
    errorText = null;
    failedMessageText = null;
    notifyListeners();

    try {
      await for (final chunk in _api.sendMessageStream(
        message: msg,
        conversationId: conversationId,
        role: _role,
      )) {
        aiMessage['text'] = aiMessage['text']! + chunk;
        notifyListeners();
      }

      if (aiMessage['text']!.isEmpty) {
        throw ApiException(ApiErrorType.server, 'Пустой ответ от AI');
      }

      status = ChatStatus.success;
      await _saveConversation();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _fail(e.type, e.message, msg, aiMessage);
      return false;
    } catch (_) {
      _fail(ApiErrorType.server, 'Неизвестная ошибка', msg, aiMessage);
      return false;
    }
  }

  /// Повтор неудачного запроса (сообщение пользователя уже в списке)
  Future<bool> retry() {
    final text = failedMessageText;
    if (text == null) return Future.value(false);
    return send(text, isRetry: true);
  }

  void _fail(
    ApiErrorType type,
    String message,
    String text,
    Map<String, String> aiMessage,
  ) {
    messages.remove(aiMessage);
    failedMessageText = text; // сообщение сохраняется для повтора
    errorText = message;
    status = switch (type) {
      ApiErrorType.offline => ChatStatus.offline,
      ApiErrorType.timeout => ChatStatus.timeout,
      _ => ChatStatus.error,
    };
    _saveConversation();
    notifyListeners();
  }

  Future<void> _loadHistory() async {
    try {
      final history = await _api.getChatHistory(conversationId);
      if (history.isEmpty || isLoading || _disposed) return;

      messages
        ..clear()
        ..addAll(
          history.map((m) {
            return {
              'text': m['content'].toString(),
              'sender': m['role'] == 'user' ? 'user' : 'ai',
              'time': DateTime.parse('${m['created_at']}Z')
                  .toLocal()
                  .toIso8601String(),
            };
          }),
        );
      status = ChatStatus.success;
      await _saveConversation();
      notifyListeners();
    } catch (e) {
      debugPrint('Ошибка загрузки истории: $e');
    }
  }

  Future<void> _saveConversation() async {
    if (messages.isEmpty) return;

    final firstUser = messages.firstWhere(
      (m) => m['sender'] == 'user',
      orElse: () => {'text': 'Новый чат'},
    );
    final title = firstUser['text']!;

    await ChatStorage.saveChat({
      'id': conversationId,
      'role': _role,
      'title': title.length > 35 ? '${title.substring(0, 35)}...' : title,
      'createdAt': createdAt.toIso8601String(),
      'messages': messages,
    });
  }
}