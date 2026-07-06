import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/user_profile.dart';
import '../../providers/providers.dart';
import '../common/delight.dart';

/// Creates or edits the local user profile: first name, last initial, gender.
///
/// No email, no password — this is identity-lite (see docs/DECISIONS.md,
/// ADR-0012). The name signs reviews ("Aaron C.") and the gender picks the
/// app's pastel flavor: pink (female), blue (male), orange (non-binary).
///
/// Used two ways:
///  - [ProfileScreen.onboarding]: first launch, shown as `home` until saved.
///  - [ProfileScreen.edit]: pushed from the map's avatar chip; pops on save.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen.onboarding({super.key}) : isOnboarding = true;
  const ProfileScreen.edit({super.key}) : isOnboarding = false;

  final bool isOnboarding;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late final TextEditingController _firstName;
  late final TextEditingController _lastInitial;
  Gender? _gender;

  @override
  void initState() {
    super.initState();
    final existing = ref.read(profileProvider);
    _firstName = TextEditingController(text: existing?.firstName ?? '');
    _lastInitial = TextEditingController(text: existing?.lastInitial ?? '');
    _gender = existing?.gender;
    _firstName.addListener(() => setState(() {}));
    _lastInitial.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastInitial.dispose();
    super.dispose();
  }

  bool get _valid =>
      _firstName.text.trim().isNotEmpty &&
      _lastInitial.text.trim().isNotEmpty &&
      _gender != null;

  Future<void> _save() async {
    if (!_valid) return;
    HapticFeedback.mediumImpact();
    final profile = UserProfile.create(
      firstName: _firstName.text,
      lastInitial: _lastInitial.text,
      gender: _gender!,
    );
    await ref.read(profileProvider.notifier).save(profile);
    if (!mounted) return;
    if (widget.isOnboarding) {
      // Nothing to do: KrappApp watches the profile and swaps home to the map.
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: widget.isOnboarding
          ? null
          : AppBar(title: const Text('Your profile')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          children: [
            if (widget.isOnboarding) ...[
              PopIn(
                from: 0.5,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '🚽',
                      style: const TextStyle(fontSize: 44),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              PopIn(
                delay: const Duration(milliseconds: 70),
                dy: 10,
                child: Text(
                  'Hi there! Who are you?',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              PopIn(
                delay: const Duration(milliseconds: 130),
                dy: 10,
                child: Text(
                  'No email, no password — just a name to sign your '
                  'reviews with.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 28),
            ],
            PopIn(
              delay: const Duration(milliseconds: 180),
              dy: 12,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _firstName,
                      textCapitalization: TextCapitalization.words,
                      autofocus: widget.isOnboarding,
                      decoration: const InputDecoration(
                        labelText: 'First name',
                        hintText: 'Aaron',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: _lastInitial,
                      textCapitalization: TextCapitalization.characters,
                      maxLength: 1,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp('[a-zA-Z]'),
                        ),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Initial',
                        hintText: 'C',
                        counterText: '',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            PopIn(
              delay: const Duration(milliseconds: 240),
              dy: 12,
              child: Text(
                'Gender',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 4),
            PopIn(
              delay: const Duration(milliseconds: 240),
              dy: 12,
              child: Text(
                'This picks your color ✨',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 12),
            PopIn(
              delay: const Duration(milliseconds: 300),
              dy: 14,
              child: Row(
                children: [
                  for (final gender in Gender.values) ...[
                    if (gender != Gender.values.first)
                      const SizedBox(width: 10),
                    Expanded(
                      child: _GenderCard(
                        gender: gender,
                        selected: _gender == gender,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _gender = gender);
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 32),
            PopIn(
              delay: const Duration(milliseconds: 360),
              dy: 14,
              child: FilledButton(
                onPressed: _valid ? _save : null,
                child: Text(
                  widget.isOnboarding ? "Let's go! 🎉" : 'Save',
                ),
              ),
            ),
            if (!widget.isOnboarding) ...[
              const SizedBox(height: 12),
              Text(
                'Your profile lives only on this device. Changing your '
                'name won\'t rename past reviews.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One selectable gender option showing the pastel it unlocks.
class _GenderCard extends StatelessWidget {
  const _GenderCard({
    required this.gender,
    required this.selected,
    required this.onTap,
  });

  final Gender gender;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final swatch = AppTheme.flavorPreview(flavorForGender(gender));

    return Squishy(
      onTap: onTap,
      haptic: false, // The caller fires selectionClick instead.
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        // Padding compensates the border-width change (16+1 == 15+2), so the
        // content box never moves — no jitter when the selection switches.
        padding: selected
            ? const EdgeInsets.symmetric(vertical: 15, horizontal: 7)
            : const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: selected
              ? swatch.withValues(alpha: 0.16)
              : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? swatch : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: swatch,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: swatch.withValues(alpha: selected ? 0.5 : 0),
                    blurRadius: selected ? 10 : 0,
                  ),
                ],
              ),
              child: selected
                  ? const Icon(Icons.check_rounded,
                      size: 18, color: Colors.white)
                  : null,
            ),
            const SizedBox(height: 8),
            Text(
              gender.label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
