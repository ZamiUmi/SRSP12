
import 'package:flutter/material.dart';
import 'chat_screen.dart';


class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  final List<Map<String, dynamic>> roles = const [
    {
      'id': 'assistant',
      'title': 'Обычный помощник',
      'description': 'Ответы на повседневные вопросы',
      'icon': Icons.auto_awesome,
    },
    {
      'id': 'teacher',
      'title': 'Учитель',
      'description': 'Объяснение сложных тем',
      'icon': Icons.school,
    },
    {
      'id': 'programmer',
      'title': 'Программист',
      'description': 'Помощь с кодом и технологиями',
      'icon': Icons.code,
    },
    {
      'id': 'translator',
      'title': 'Переводчик',
      'description': 'Перевод текстов и предложений',
      'icon': Icons.translate,
    },
    {
      'id': 'consultant',
      'title': 'Консультант',
      'description': 'Советы и помощь в принятии решений',
      'icon': Icons.support_agent,
    },

  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Выберите помощника'),
        backgroundColor: const Color(0xFF19182B),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Кто поможет тебе сегодня?',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          ...roles.map((role) {
            return Card(
              color: const Color(0xFF29283D),
              margin: const EdgeInsets.only(bottom: 14),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: Icon(
                  role['icon'] as IconData,
                  color: const Color(0xFFB69CFF),
                  size: 32,
                ),
                title: Text(
                  role['title'] as String,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  role['description'] as String,
                ),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                     builder: (context) => ChatScreen(
                        role: role['id'] as String,
                      ),
                    ),
                  );
                }, 
              ),
            );
          }),
        ],
      ),
    );
  }
}
