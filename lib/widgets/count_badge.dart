import 'package:material_ui/material_ui.dart';

/// An icon with a live number in the corner (hidden at zero).
class CountBadge extends StatelessWidget {
  final int count;
  final Widget child;

  const CountBadge({super.key, required this.count, required this.child});

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: count > 0,
      backgroundColor: const Color(0xFFE5484D),
      label: Text(count > 99 ? '99+' : '$count'),
      child: child,
    );
  }
}
