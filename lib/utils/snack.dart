import 'package:material_ui/material_ui.dart';

/// One SnackBar style for the whole app. [onUndo] adds an UNDO button;
/// [actionLabel] + [onAction] add any other button. Returns the controller,
/// so a caller can react when it closes.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showSnack(
  BuildContext context,
  String message, {
  VoidCallback? onUndo,
  String? actionLabel,
  VoidCallback? onAction,
  bool error = false,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  final scheme = Theme.of(context).colorScheme;
  final label = onUndo != null ? 'UNDO' : actionLabel;
  final action = onUndo ?? onAction;
  return messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: error ? scheme.error : null,
      duration: Duration(seconds: action == null ? 2 : 4),
      // With an action the SnackBar would otherwise stay until tapped.
      persist: false,
      action: action == null || label == null
          ? null
          : SnackBarAction(label: label, onPressed: action),
    ),
  );
}
