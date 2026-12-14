import 'package:flutter_test/flutter_test.dart';
import 'package:timbreflow/main.dart';

void main() {
  testWidgets('TimbreFlow opens the MIDI player', (tester) async {
    await tester.pumpWidget(const TimbreFlowApp());
    expect(find.text('TimbreFlow'), findsOneWidget);
    expect(find.text('Biblioteca MIDI'), findsOneWidget);
  });
}
