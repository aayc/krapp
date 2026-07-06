import 'dart:convert';

/// Gender selection. Deliberately lightweight — it drives the review author
/// label context and, more importantly, the app's pastel theme flavor.
enum Gender {
  male('male', 'Male'),
  female('female', 'Female'),
  nonbinary('nonbinary', 'Non-binary');

  const Gender(this.id, this.label);

  /// Stable id used for persistence (never rename).
  final String id;
  final String label;

  static Gender? fromId(String? id) {
    for (final g in Gender.values) {
      if (g.id == id) return g;
    }
    return null;
  }
}

/// A local, no-signup user profile: just enough identity to attribute reviews
/// ("Aaron C.") and personalise the theme. Stored on-device in
/// SharedPreferences — deliberately NOT in Firebase, so there's no PII in the
/// backend beyond the label users choose to publish with their reviews.
class UserProfile {
  const UserProfile({
    required this.firstName,
    required this.lastInitial,
    required this.gender,
  });

  final String firstName;

  /// Single uppercase letter, e.g. "C" for Chan.
  final String lastInitial;

  final Gender gender;

  /// How the user appears on their reviews, e.g. "Aaron C."
  String get displayName => '$firstName $lastInitial.';

  /// Letter shown in the map avatar chip.
  String get avatarInitial =>
      firstName.isEmpty ? '?' : firstName[0].toUpperCase();

  /// Normalises input: trims the name, uppercases + truncates the initial.
  factory UserProfile.create({
    required String firstName,
    required String lastInitial,
    required Gender gender,
  }) {
    final initial = lastInitial.trim();
    return UserProfile(
      firstName: firstName.trim(),
      lastInitial: initial.isEmpty ? '' : initial[0].toUpperCase(),
      gender: gender,
    );
  }

  String toJson() => jsonEncode({
        'firstName': firstName,
        'lastInitial': lastInitial,
        'gender': gender.id,
      });

  /// Returns null for malformed/legacy payloads (caller falls back to
  /// re-running onboarding rather than crashing).
  static UserProfile? fromJson(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return null;
      final gender = Gender.fromId(map['gender'] as String?);
      final firstName = (map['firstName'] as String?)?.trim() ?? '';
      final lastInitial = (map['lastInitial'] as String?)?.trim() ?? '';
      if (gender == null || firstName.isEmpty || lastInitial.isEmpty) {
        return null;
      }
      return UserProfile(
        firstName: firstName,
        lastInitial: lastInitial,
        gender: gender,
      );
    } catch (_) {
      return null;
    }
  }
}
