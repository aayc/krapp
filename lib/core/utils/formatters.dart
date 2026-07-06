import 'package:intl/intl.dart';

/// Small presentation helpers used across screens. Keeping them here means
/// dates, ratings, and distances read consistently everywhere in the UI.
class Formatters {
  Formatters._();

  /// e.g. "Jul 5, 2026". Absolute date for review timestamps.
  static String date(int epochMillis) {
    final dt = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return DateFormat.yMMMd().format(dt);
  }

  /// Relative, human-friendly age of a timestamp, e.g. "3 days ago".
  static String relativeTime(int epochMillis) {
    final now = DateTime.now();
    final then = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    final diff = now.difference(then);

    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    if (diff.inDays < 30) return '${(diff.inDays / 7).floor()}w ago';
    if (diff.inDays < 365) return '${(diff.inDays / 30).floor()}mo ago';
    return '${(diff.inDays / 365).floor()}y ago';
  }

  /// One-decimal rating, e.g. "4.3". Returns "New" when there are no reviews.
  static String rating(double average, int count) {
    if (count == 0) return 'New';
    return average.toStringAsFixed(1);
  }

  /// Compact distance label, e.g. "120 m" or "3.4 km".
  static String distance(double meters) {
    if (meters < 1000) return '${meters.round()} m';
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  /// "1 review" / "12 reviews".
  static String reviewCount(int count) {
    return count == 1 ? '1 review' : '$count reviews';
  }
}
