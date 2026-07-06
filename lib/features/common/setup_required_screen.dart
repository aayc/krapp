import 'package:flutter/material.dart';

/// Shown when the app launches without valid Firebase credentials (i.e. the
/// placeholder `firebase_options.dart` is still in place, or initialization
/// failed). Rather than crashing with a stack trace, we explain exactly what to
/// do. See docs/SETUP.md for the full walkthrough.
class SetupRequiredScreen extends StatelessWidget {
  const SetupRequiredScreen({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.construction_rounded, size: 56, color: scheme.primary),
                const SizedBox(height: 16),
                Text(
                  'Finish setup to run Krapp',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'The app is wired up but still needs your own Firebase project '
                  'and Google Maps key.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                _Step(
                  number: 1,
                  title: 'Fill in Firebase config',
                  detail: 'Set the FIREBASE_* values in .env '
                      '(copy from .env.example).',
                ),
                _Step(
                  number: 2,
                  title: 'Add a Google Maps key',
                  detail: 'Put GOOGLE_MAPS_API_KEY in .env, then run '
                      './tool/gen_ios_secrets.sh',
                ),
                _Step(
                  number: 3,
                  title: 'Deploy security rules',
                  detail: 'firebase deploy --only database,storage',
                ),
                _Step(
                  number: 4,
                  title: 'Or just preview the UI',
                  detail: 'flutter run --dart-define=DEMO_MODE=true '
                      '(seeded demo data, no backend).',
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.errorContainer.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    message,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onErrorContainer,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Full instructions: docs/SETUP.md',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.detail,
  });

  final int number;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: scheme.primaryContainer,
            child: Text(
              '$number',
              style: TextStyle(
                color: scheme.onPrimaryContainer,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
