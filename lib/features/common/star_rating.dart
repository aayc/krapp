import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Read-only star row for showing an average rating (supports half stars).
class StarRatingDisplay extends StatelessWidget {
  const StarRatingDisplay({
    super.key,
    required this.rating,
    this.size = 18,
    this.color,
  });

  final double rating;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final starColor = color ?? const Color(0xFFF5A623);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final position = index + 1;
        IconData icon;
        if (rating >= position) {
          icon = Icons.star_rounded;
        } else if (rating >= position - 0.5) {
          icon = Icons.star_half_rounded;
        } else {
          icon = Icons.star_outline_rounded;
        }
        return Icon(icon, size: size, color: starColor);
      }),
    );
  }
}

/// Interactive 1–5 star selector used in the review form.
class StarRatingInput extends StatelessWidget {
  const StarRatingInput({
    super.key,
    required this.value,
    required this.onChanged,
    this.size = 44,
  });

  /// Current selection, 0 means "not yet rated".
  final int value;
  final ValueChanged<int> onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    const starColor = Color(0xFFF5A623);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (index) {
        final position = index + 1;
        final selected = position <= value;
        return Semantics(
          button: true,
          label: '$position star${position == 1 ? '' : 's'}',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              onChanged(position);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              // Keying on `selected` restarts the tween when a star flips
              // state, so newly selected stars bounce in with an elastic pop
              // (going 2 -> 5 stars bounces stars 3-5, not the whole row).
              child: TweenAnimationBuilder<double>(
                key: ValueKey('star-$position-$selected'),
                tween: Tween(begin: selected ? 0.4 : 1.0, end: 1.0),
                duration: const Duration(milliseconds: 500),
                curve: Curves.elasticOut,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Icon(
                  selected ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: size,
                  color: selected
                      ? starColor
                      : Theme.of(context).colorScheme.outline,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
