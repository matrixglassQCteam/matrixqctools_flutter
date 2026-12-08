import 'package:flutter_test/flutter_test.dart';
import 'package:qctools_flutter/main.dart';

void main() {
  testWidgets('shows QC measurement modules and their forms', (tester) async {
    await tester.pumpWidget(const QcToolsApp());

    expect(find.text('RG / CP'), findsNWidgets(2));
    expect(find.text('New measurement'), findsOneWidget);
    expect(find.text('Standerd'), findsOneWidget);

    await tester.tap(find.text('Tempering'));
    await tester.pumpAndSettle();

    expect(find.text('Tempering'), findsNWidgets(2));
    expect(find.text('Project'), findsOneWidget);
  });
}
