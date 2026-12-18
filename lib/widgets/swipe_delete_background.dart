import 'package:material_ui/material_ui.dart';

/// LW8: the red strip behind a Dismissible, with Icons.delete.
class SwipeDeleteBackground extends StatelessWidget {
  final String label;
  final BorderRadius borderRadius;

  const SwipeDeleteBackground({
    super.key,
    this.label = 'Delete',
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: const Color(0xFFE5484D),
        borderRadius: borderRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.delete, color: Colors.white),
        ],
      ),
    );
  }
}
