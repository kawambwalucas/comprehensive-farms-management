import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:agricore/providers/language_provider.dart';
import 'package:agricore/screens/auth/login_screen.dart';

void main() {
  testWidgets('Agricore welcome smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => LanguageProvider(),
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Agricore'), findsWidgets);
    expect(find.textContaining('Empowering Your Farm'), findsOneWidget);
  });
}
