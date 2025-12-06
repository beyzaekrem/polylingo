import 'package:flutter_test/flutter_test.dart';
import 'package:polylingo/providers/streak_provider.dart';
import 'package:polylingo/providers/theme_provider.dart';
import 'package:polylingo/main.dart';

void main() {
  testWidgets('App loads successfully', (WidgetTester tester) async {
    final streakProvider = StreakProvider();
    final themeProvider = ThemeProvider();
    
    await tester.pumpWidget(PolyLingoApp(
      streakProvider: streakProvider,
      themeProvider: themeProvider,
    ));
    
    expect(find.text('PolyLingo'), findsOneWidget);
  });
}
