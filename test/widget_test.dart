import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustago/home_map.dart';
import 'package:ustago/map_screen.dart';
import 'package:ustago/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ustago/orders.dart';
import 'package:ustago/profile.dart';

void main() {
  setUp(() => mapTiles = false);

  testWidgets('xarita mijoz joyi va navigator tugmasini ko‘rsatadi',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: MapScreen(latitude: 41.31, longitude: 69.28, tiles: false)));
    await tester.pump();
    expect(find.byIcon(Icons.location_on), findsOneWidget);
    expect(find.text('Yandexda yo‘l ko‘rsatish'), findsOneWidget);
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('mijoz ro‘yxatdan o‘tadi, usta uchun rasm shart',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    profile.value = null;

    await tester.pumpWidget(const UstaGoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Men mijozman'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ali Valiyev');
    await tester.enterText(fields.at(1), '+998901234567');
    await tester.ensureVisible(find.text('Davom etish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Davom etish'));
    await tester.pumpAndSettle();
    expect(profile.value?.isMaster, isFalse);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Usta rejimiga o‘tish'));
    await tester.pumpAndSettle();
    expect(find.text('Rasmingiz (shart)'), findsOneWidget);
  });

  testWidgets('buyurtma berish va bekor qilish', (tester) async {
    profile.value = const Profile(
        isMaster: false, name: 'Ali', phone: '+998901234567');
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
    await tester.ensureVisible(find.text('To‘lov usuli'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('To‘lov usuli'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Karta'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yaxshi'));
    await tester.pumpAndSettle();
    expect(find.text('Yangi buyurtma'), findsOneWidget);
    expect(find.text('To‘lov: Karta'), findsOneWidget);

    await tester.ensureVisible(find.text('Bekor qilish'));
    await tester.tap(find.text('Bekor qilish'));
    await tester.pumpAndSettle();
    expect(find.text('Bekor qilindi'), findsOneWidget);
  });

  testWidgets('usta sahifasi: selfisiz ishga chiqib bo‘lmaydi', (tester) async {
    profile.value = const Profile(
        isMaster: true,
        name: 'Vali',
        phone: '+998901234567',
        service: 'Elektrik',
        district: 'Chilonzor',
        experience: 5);
    tester.view.physicalSize = const Size(1170, 4500);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const UstaGoApp());
    await tester.pumpAndSettle();
    expect(find.text('Bugungi daromad'), findsOneWidget);
    expect(find.text('Ishlarim'), findsOneWidget);
    expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
        isNull);
  });
}
