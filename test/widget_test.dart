import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_swine/screens/welcome_page.dart';

void main() {
  testWidgets('la bienvenida muestra la marca de SmartSwine', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: WelcomePage()));
    expect(find.text('SmartSwine'), findsOneWidget);
    expect(find.text('Cuidar mejor comienza aquí'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });
}
