import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// HOT / NEW / -15% label over a tour picture.
class TourBadge extends StatelessWidget {
  final String text;
  const TourBadge(this.text, {super.key});

  Color get _color => switch (text) {
    'HOT' => const Color(0xFFE5484D),
    'NEW' => AppTheme.seed,
    _ => AppTheme.sunset, // discounts
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
