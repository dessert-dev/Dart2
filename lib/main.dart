import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'services/secure_vault.dart';

Future<void> main() async {
  // Plugins (shared_preferences, secure storage) need the binding before
  // runApp().
  WidgetsFlutterBinding.ensureInitialized();
  // Load everything the first frame needs: the theme, the basket and the
  // session. So a dark-mode user sees no white flash, and a logged-in user
  // never sees the login screen flash by.
  final prefs = await SharedPreferences.getInstance();
  const vault = SecureVault();
  final session = await vault.readSession();
  runApp(SteppeTrailsApp(prefs: prefs, vault: vault, savedSession: session));
}
