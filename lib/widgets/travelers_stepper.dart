import 'package:material_ui/material_ui.dart';

/// − 2 travelers +  (HW9: quantity increment / decrement)
class TravelersStepper extends StatelessWidget {
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final bool compact;

  /// False greys out both buttons (sold out, nothing more can be added).
  final bool enabled;

  const TravelersStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 10,
    this.compact = false,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final size = compact ? 30.0 : 40.0;
    Widget button(IconData icon, String tip, int next, bool enabled) =>
        SizedBox(
          width: size,
          height: size,
          child: IconButton.filledTonal(
            padding: EdgeInsets.zero,
            iconSize: compact ? 16 : 20,
            tooltip: tip,
            onPressed: enabled ? () => onChanged(next) : null,
            icon: Icon(icon),
          ),
        );

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(size),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(
            Icons.remove_rounded,
            'One traveler less',
            value - 1,
            enabled && value > min,
          ),
          SizedBox(
            width: compact ? 30 : 40,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: compact ? 14 : 17,
              ),
            ),
          ),
          button(
            Icons.add_rounded,
            'One traveler more',
            value + 1,
            enabled && value < max,
          ),
        ],
      ),
    );
  }
}
