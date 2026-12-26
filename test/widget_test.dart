import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustago/main.dart';
import 'package:ustago/orders.dart';

void main() {
  testWidgets('buyurtma berish va bekor qilish', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const UstaGoApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Elektrik'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elektrik'));
    await tester.pumpAndSettle();

    final confirm = find.text('Buyurtmani tasdiqlash');
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(orders.value, isEmpty);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Rozetka ishlamayapti');
    await tester.enterText(fields.at(1), 'Chilonzor 9, 12-uy');
    await tester.enterText(fields.at(2), '+998901234567');
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yaxshi'));
    await tester.pumpAndSettle();
    expect(find.text('Yangi buyurtma'), findsOneWidget);

    await tester.ensureVisible(find.text('Bekor qilish'));
    await tester.tap(find.text('Bekor qilish'));
    await tester.pumpAndSettle();
    expect(find.text('Bekor qilindi'), findsOneWidget);
  });
}
