
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ChatStorage {
  static const String _storageKey = 'chat_conversations';

  // Получение всех сохранённых диалогов
  static Future<List<Map<String, dynamic>>> getChats() async {
    final prefs = await SharedPreferences.getInstance();

    final data = prefs.getString(_storageKey);

    if (data == null) return [];

    final List<dynamic> decoded = jsonDecode(data);

    return decoded.map((chat) {
      return Map<String, dynamic>.from(chat);
    }).toList();
  }

  // Сохранение диалога
  static Future<void> saveChat(
    Map<String, dynamic> conversation,
  ) async {
    final chats = await getChats();

    final index = chats.indexWhere(
      (chat) => chat['id'] == conversation['id'],
    );

    if (index == -1) {
      chats.insert(0, conversation);
    } else {
      chats[index] = conversation;
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _storageKey,
      jsonEncode(chats),
    );
  }

  // Удаление диалога
  static Future<void> deleteChat(String id) async {
    final chats = await getChats();

    chats.removeWhere((chat) => chat['id'] == id);

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _storageKey,
      jsonEncode(chats),
    );
  }
}
