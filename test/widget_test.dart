import 'package:flutter_test/flutter_test.dart';
import 'package:memory_matching_app/main.dart';

void main() {
  testWidgets('match making welcome page renders', (tester) async {
    await tester.pumpWidget(const MatchMakingApp());

    expect(find.text('Match Making'), findsOneWidget);
    expect(find.text('Let’s start'), findsOneWidget);
    expect(find.text('Leaderboard'), findsOneWidget);
  });
}
