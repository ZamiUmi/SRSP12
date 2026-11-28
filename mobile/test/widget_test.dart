import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/main.dart';

void main() {
  testWidgets('Welcome screen displays correctly',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyAIAssistant());

    expect(find.text('My AI Assistant'), findsOneWidget);
    expect(find.text('Начать общение'), findsOneWidget);
  });
}