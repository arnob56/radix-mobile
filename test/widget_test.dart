import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:radix_mobile/main.dart';

void main() {
  testWidgets('RadixMobileApp converts 25.625, toggles Bangla, and opens 1s/2s Complement tab',
      (WidgetTester tester) async {
    await tester.pumpWidget(const RadixMobileApp(enableAutoUpdateCheck: false));

    // Initial Base Converter shows 25.625 -> 11001.101, 31.5, 19.A
    expect(find.text('11001.101'), findsWidgets);
    expect(find.text('31.5'), findsOneWidget);
    expect(find.text('19.A'), findsOneWidget);

    // Scroll to MSB & LSB Bit Diagram
    await tester.scrollUntilVisible(
      find.text('MSB'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('MSB'), findsWidgets);
    expect(find.text('LSB'), findsWidgets);

    // Switch to Bangla
    await tester.tap(find.text('বাংলা'));
    await tester.pump();
    expect(find.text('সংখ্যা রূপান্তর'), findsOneWidget);
    expect(find.text('১ ও ২-এর পরিপূরক'), findsOneWidget);

    // Switch to 1's & 2's Complement tab
    await tester.tap(find.text('১ ও ২-এর পরিপূরক'));
    await tester.pump();
    expect(find.text('১-এর ও ২-এর পরিপূরক নির্ণয়'), findsOneWidget);
    expect(find.text('1101 0101'), findsOneWidget);
    expect(find.text('1101 0110'), findsOneWidget);

    // Switch back to English
    await tester.tap(find.text('English'));
    await tester.pump();
    expect(find.text("1's & 2's Complement Calculator"), findsOneWidget);

    // Footer shows Radix Lab 2027 and reveals developer details after 7 taps
    final footer = find.text('Radix Lab 2027');
    expect(footer, findsOneWidget);
    for (var i = 0; i < 6; i++) {
      await tester.tap(footer);
      await tester.pump();
    }
    expect(find.text('Developed by Abrar Shahrier Arnab'), findsNothing);

    await tester.tap(footer);
    await tester.pumpAndSettle();
    expect(find.text('Developed by Abrar Shahrier Arnab'), findsOneWidget);
    expect(find.text('Software Engineer'), findsOneWidget);
    expect(find.text('Built on 19th December'), findsOneWidget);
    expect(find.text('Tech stack: Flutter and Dart'), findsOneWidget);
  });
}
