import 'package:campus_notify/pages/announcement_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AnnouncementPage menampilkan ID pengumuman dari deep link', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AnnouncementPage(id: '3'),
      ),
    );

    expect(find.text('Pengumuman #3'), findsOneWidget);
    expect(find.text('ID Pengumuman (Deep Link Payload): 3'), findsOneWidget);
  });
}
