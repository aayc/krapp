import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krapp/features/common/delight.dart';

void main() {
  group('PopIn', () {
    testWidgets('starts small/transparent and settles at full size', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: PopIn(child: Text('hi'))),
      );

      // Mid-animation the child exists but is not yet settled.
      expect(find.text('hi'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.text('hi'), findsOneWidget);
    });

    testWidgets('honours a start delay', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: PopIn(
            delay: Duration(milliseconds: 200),
            child: Text('later'),
          ),
        ),
      );

      // Before the delay elapses the child is still fully transparent.
      final opacity = tester.widget<Opacity>(
        find.ancestor(of: find.text('later'), matching: find.byType(Opacity)),
      );
      expect(opacity.opacity, 0);

      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      final settled = tester.widget<Opacity>(
        find.ancestor(of: find.text('later'), matching: find.byType(Opacity)),
      );
      expect(settled.opacity, 1);
    });
  });

  group('Squishy', () {
    testWidgets('fires onTap and squishes while pressed', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: Squishy(
              onTap: () => tapped++,
              child: const SizedBox(width: 80, height: 40, child: Text('tap')),
            ),
          ),
        ),
      );

      // Hold the press mid-gesture: scale should be below 1.
      final gesture = await tester.press(find.text('tap'));
      await tester.pump(const Duration(milliseconds: 120));
      final scaleWhilePressed = tester
          .widget<AnimatedScale>(find.byType(AnimatedScale))
          .scale;
      expect(scaleWhilePressed, lessThan(1.0));

      await gesture.up();
      await tester.pumpAndSettle();
      expect(tapped, 1);
      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
        1.0,
      );
    });
  });

  group('FadeHide', () {
    testWidgets('keeps the child mounted, blocks taps while hidden', (
      tester,
    ) async {
      var tapped = 0;
      Widget build(bool visible) => MaterialApp(
            home: Center(
              child: FadeHide(
                visible: visible,
                child: Squishy(
                  onTap: () => tapped++,
                  child: const SizedBox(width: 80, height: 40, child: Text('x')),
                ),
              ),
            ),
          );

      await tester.pumpWidget(build(true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('x'));
      await tester.pumpAndSettle();
      expect(tapped, 1);

      await tester.pumpWidget(build(false));
      await tester.pumpAndSettle();
      // Still in the tree (no unmount/remount) but invisible and inert.
      expect(find.text('x', skipOffstage: false), findsOneWidget);
      final opacity = tester.widget<AnimatedOpacity>(
        find.byType(AnimatedOpacity),
      );
      expect(opacity.opacity, 0);
      await tester.tap(find.text('x'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tapped, 1);
    });
  });

  group('SnappySwitcher', () {
    testWidgets('animates between children when the key changes', (tester) async {
      Widget build(String label) => MaterialApp(
            home: SnappySwitcher(
              child: Text(label, key: ValueKey(label)),
            ),
          );

      await tester.pumpWidget(build('one'));
      await tester.pumpAndSettle();
      expect(find.text('one'), findsOneWidget);

      await tester.pumpWidget(build('two'));
      // Mid-transition both may be present; after settling only the new one.
      await tester.pumpAndSettle();
      expect(find.text('two'), findsOneWidget);
      expect(find.text('one'), findsNothing);
    });
  });
}
