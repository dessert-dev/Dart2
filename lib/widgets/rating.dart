import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// ★ 4.8 (812)
class Rating extends StatelessWidget {
  final double value;
  final int? reviews;
  final double size;

  const Rating({super.key, required this.value, this.reviews, this.size = 14});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, size: size + 2, color: AppTheme.star),
        const SizedBox(width: 2),
        Text(
          value.toStringAsFixed(1),
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w700),
        ),
        if (reviews != null) ...[
          const SizedBox(width: 3),
          Text(
            '($reviews)',
            style: TextStyle(fontSize: size - 1, color: muted),
          ),
        ],
      ],
    );
  }
}
