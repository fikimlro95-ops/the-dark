import 'package:flutter_test/flutter_test.dart';

import 'package:thed/main.dart';

void main() {
  testWidgets('App should render MainMenuScreen', (WidgetTester tester) async {
    await tester.pumpWidget(const TheDarkApp());

    // Verifikasi judul game muncul di Main Menu
    expect(find.text('THE DARK'), findsOneWidget);

    // Verifikasi tombol navigasi ada
    expect(find.text('Play Game'), findsOneWidget);
    expect(find.text('Shop'), findsOneWidget);
  });
}
