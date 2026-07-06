import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'features/common/setup_required_screen.dart';
import 'features/map/map_screen.dart';
import 'features/profile/profile_screen.dart';
import 'providers/providers.dart';

/// Root widget. Applies theming and picks the initial screen.
///
/// Screen priority:
///  1. [setupError] set → setup instructions (Firebase failed/unconfigured).
///  2. No local profile yet → cute onboarding (name + gender).
///  3. Otherwise → the map.
///
/// The theme's pastel flavor follows the profile's gender (ADR-0012):
/// pink (female) / blue (male) / orange (non-binary). Changing the profile
/// re-themes the whole app live (MaterialApp animates the switch).
class KrappApp extends ConsumerWidget {
  const KrappApp({super.key, this.setupError});

  final String? setupError;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final flavor = flavorForGender(profile?.gender);

    final Widget home;
    if (setupError != null) {
      home = SetupRequiredScreen(message: setupError!);
    } else if (profile == null) {
      home = const ProfileScreen.onboarding();
    } else {
      home = const MapScreen();
    }

    return MaterialApp(
      title: 'Krapp',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(flavor),
      darkTheme: AppTheme.dark(flavor),
      themeMode: ThemeMode.system,
      themeAnimationDuration: const Duration(milliseconds: 350),
      themeAnimationCurve: Curves.easeOutCubic,
      home: home,
    );
  }
}
