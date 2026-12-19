import 'package:flutter_test/flutter_test.dart';
import 'package:tally/shared_widgets/widgets.dart';

void main() {
  testWidgets('chunky action responds to touch', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: theme(),
        home: GradientScaffold([ChunkyButton('Test', () => tapped = true)]),
      ),
    );
    await tester.tap(find.text('Test'));
    expect(tapped, isTrue);
  });
}
