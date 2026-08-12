import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:attendance_manager/main.dart';

void main() {
  testWidgets('App loads smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: AttendanceManagerApp(),
      ),
    );
    expect(find.byType(AttendanceManagerApp), findsOneWidget);
  });
}
