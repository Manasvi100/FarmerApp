import 'package:flutter/material.dart';
import '../../app_theme.dart';

class RatingWidget extends StatefulWidget {
  final int initialRating;
  final Function(int) onRatingChanged;
  final double size;

  const RatingWidget({
    super.key,
    this.initialRating = 0,
    required this.onRatingChanged,
    this.size = 32,
  });

  @override
  State<RatingWidget> createState() => _RatingWidgetState();
}

class _RatingWidgetState extends State<RatingWidget> {
  late int _currentRating;

  @override
  void initState() {
    super.initState();
    _currentRating = widget.initialRating;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final starValue = index + 1;
        return GestureDetector(
          onTap: () {
            setState(() => _currentRating = starValue);
            widget.onRatingChanged(starValue);
          },
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Icon(
              starValue <= _currentRating
                  ? Icons.star_rounded
                  : Icons.star_outline_rounded,
              key: ValueKey('$starValue-${starValue <= _currentRating}'),
              size: widget.size,
              color: starValue <= _currentRating
                  ? AppTheme.accent
                  : AppTheme.textLight,
            ),
          ),
        );
      }),
    );
  }
}

// Read-only rating display
class StarDisplay extends StatelessWidget {
  final double rating;
  final int count;
  final double size;

  const StarDisplay(
      {super.key, required this.rating, this.count = 0, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...List.generate(5, (i) {
          if (i < rating.floor()) {
            return Icon(Icons.star_rounded, size: size, color: AppTheme.accent);
          } else if (i < rating) {
            return Icon(Icons.star_half_rounded,
                size: size, color: AppTheme.accent);
          } else {
            return Icon(Icons.star_outline_rounded,
                size: size, color: AppTheme.textLight.withOpacity(0.4));
          }
        }),
        if (count > 0) ...[
          const SizedBox(width: 4),
          Text(
            '${rating.toStringAsFixed(1)} ($count)',
            style: TextStyle(
                fontSize: size * 0.75,
                color: AppTheme.textLight,
                fontFamily: 'Poppins'),
          ),
        ],
      ],
    );
  }
}
