import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krapp/core/theme/app_theme.dart';
import 'package:krapp/data/models/user_profile.dart';
import 'package:krapp/features/profile/profile_screen.dart';
import 'package:krapp/providers/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('UserProfile', () {
    test('normalises input and formats the display name', () {
      final profile = UserProfile.create(
        firstName: '  Aaron ',
        lastInitial: 'chan',
        gender: Gender.male,
      );
      expect(profile.firstName, 'Aaron');
      expect(profile.lastInitial, 'C');
      expect(profile.displayName, 'Aaron C.');
      expect(profile.avatarInitial, 'A');
    });

    test('round-trips through JSON', () {
      final original = UserProfile.create(
        firstName: 'Sam',
        lastInitial: 'K',
        gender: Gender.nonbinary,
      );
      final restored = UserProfile.fromJson(original.toJson());
      expect(restored, isNotNull);
      expect(restored!.firstName, 'Sam');
      expect(restored.lastInitial, 'K');
      expect(restored.gender, Gender.nonbinary);
    });

    test('rejects malformed or incomplete JSON', () {
      expect(UserProfile.fromJson(null), isNull);
      expect(UserProfile.fromJson(''), isNull);
      expect(UserProfile.fromJson('not json'), isNull);
      expect(UserProfile.fromJson('{"firstName":"A"}'), isNull);
      expect(
        UserProfile.fromJson(
          '{"firstName":"A","lastInitial":"B","gender":"alien"}',
        ),
        isNull,
      );
    });
  });

  group('ProfileController', () {
    test('loads from prefs and persists saves', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(container.read(profileProvider), isNull);

      final profile = UserProfile.create(
        firstName: 'Riley',
        lastInitial: 'M',
        gender: Gender.female,
      );
      await container.read(profileProvider.notifier).save(profile);

      expect(container.read(profileProvider)?.displayName, 'Riley M.');

      // A fresh container (fresh app start) reads the persisted value back.
      final container2 = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container2.dispose);
      expect(container2.read(profileProvider)?.displayName, 'Riley M.');
      expect(container2.read(profileProvider)?.gender, Gender.female);
    });
  });

  group('ProfileScreen', () {
    testWidgets('gender selection never shifts card content (no jitter)', (
      tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: ProfileScreen.onboarding()),
        ),
      );
      await tester.pumpAndSettle();

      final before = tester.getTopLeft(find.text('Male'));

      // Select Male: mid-animation and settled, its label must not move
      // (border growth is compensated by padding, ADR-0012 screen).
      await tester.tap(find.text('Male'));
      await tester.pump(const Duration(milliseconds: 110));
      expect(tester.getTopLeft(find.text('Male')), before);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Male')), before);

      // Moving the selection away must not move it either.
      await tester.tap(find.text('Female'));
      await tester.pump(const Duration(milliseconds: 110));
      expect(tester.getTopLeft(find.text('Male')), before);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Male')), before);
    });
  });

  group('Theme flavors', () {
    test('gender maps to pink/blue/orange; default is pink', () {
      expect(flavorForGender(Gender.female), ThemeFlavor.pink);
      expect(flavorForGender(Gender.male), ThemeFlavor.blue);
      expect(flavorForGender(Gender.nonbinary), ThemeFlavor.orange);
      expect(flavorForGender(null), ThemeFlavor.pink);
    });

    test('each flavor has a distinct primary and uses Lato', () {
      final pink = AppTheme.light(ThemeFlavor.pink);
      final blue = AppTheme.light(ThemeFlavor.blue);
      final orange = AppTheme.light(ThemeFlavor.orange);

      final primaries = {
        pink.colorScheme.primary,
        blue.colorScheme.primary,
        orange.colorScheme.primary,
      };
      expect(primaries.length, 3, reason: 'flavors must look different');

      for (final theme in [pink, blue, orange]) {
        expect(theme.textTheme.bodyMedium?.fontFamily, 'Lato');
      }
    });
  });
}
