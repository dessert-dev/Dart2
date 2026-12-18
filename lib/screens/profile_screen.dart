import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import '../blocs/auth/auth_cubit.dart';
import '../blocs/auth/auth_state.dart';
import '../providers/diary_provider.dart';
import '../providers/packing_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/trips_provider.dart';
import '../providers/wishlist_provider.dart';
import '../services/secure_vault.dart';
import '../utils/confirm.dart';
import '../utils/snack.dart';
import 'login_screen.dart';
import 'packing_screen.dart';

/// LW11: user name (auto-loaded on launch), dark mode, packing list and the
/// encrypted vault.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final _name = TextEditingController(
    text: context.read<SettingsProvider>().userName,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _saveName() {
    FocusScope.of(context).unfocus();
    context.read<SettingsProvider>().setUserName(_name.text);
    showSnack(context, 'Name saved on this phone');
  }

  Future<void> _logout() async {
    final ok = await confirm(
      context,
      title: 'Log out?',
      message: 'Your basket, trips and diary stay on this phone.',
      confirmLabel: 'Log out',
      destructive: false,
    );
    if (!ok || !mounted) return;
    await context.read<AuthCubit>().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final settings = context.watch<SettingsProvider>();
    final auth = context.watch<AuthCubit>().state;
    final email = auth is AuthSuccess ? auth.email : '';
    final name = settings.userName.isEmpty ? 'Traveler' : settings.userName;
    final packing = context.watch<PackingProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: scheme.primary,
                    child: Text(
                      name[0].toUpperCase(),
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: scheme.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          email,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const _Stats(),
          const SizedBox(height: 18),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _saveName(),
            decoration: InputDecoration(
              labelText: 'Your name',
              prefixIcon: const Icon(Icons.badge_outlined),
              suffixIcon: IconButton(
                tooltip: 'Save name',
                onPressed: _saveName,
                icon: const Icon(Icons.check_rounded),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Dark mode'),
                  subtitle: const Text('Saved, survives a restart'),
                  value: settings.isDarkMode,
                  onChanged: settings.setDarkMode,
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.backpack_outlined),
                  title: const Text('Packing list'),
                  subtitle: Text(
                    packing.total == 0
                        ? 'Nothing added yet'
                        : '${packing.packedCount} of ${packing.total} packed',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PackingScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const _VaultCard(),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: _logout,
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50)),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats();

  @override
  Widget build(BuildContext context) {
    final trips = context.select<TripsProvider, int>((p) => p.count);
    final saved = context.select<WishlistProvider, int>((p) => p.count);
    final diary = context.select<DiaryProvider, int>((p) => p.count);
    Widget stat(String value, String label, IconData icon) => Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(label, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
    return Row(
      children: [
        stat('$trips', 'Trips', Icons.confirmation_number_outlined),
        const SizedBox(width: 10),
        stat('$saved', 'Saved', Icons.favorite_border_rounded),
        const SizedBox(width: 10),
        stat('$diary', 'Photos', Icons.photo_outlined),
      ],
    );
  }
}

/// LW11, Feature 4: a mock partner API token kept in encrypted storage.
class _VaultCard extends StatefulWidget {
  const _VaultCard();

  @override
  State<_VaultCard> createState() => _VaultCardState();
}

class _VaultCardState extends State<_VaultCard> {
  late Future<String> _token = context.read<SecureVault>().readApiToken();
  bool _visible = false;

  static String mask(String token) {
    if (token.length <= 12) return '•' * token.length;
    return '${token.substring(0, 8)}${'•' * 12}${token.substring(token.length - 4)}';
  }

  void _regenerate() {
    setState(() {
      _visible = false;
      _token = context.read<SecureVault>().regenerateApiToken();
    });
    showSnack(context, 'New token saved in the vault');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.shield_outlined, color: scheme.primary),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Secure vault',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
                IconButton(
                  tooltip: 'New token',
                  onPressed: _regenerate,
                  icon: const Icon(Icons.autorenew_rounded),
                ),
              ],
            ),
            const SizedBox(height: 4),
            FutureBuilder<String>(
              future: _token,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(8),
                    child: LinearProgressIndicator(),
                  );
                }
                final token = snapshot.data!;
                return Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        _visible ? token : mask(token),
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: _visible ? 'Hide token' : 'Show token',
                      onPressed: () => setState(() => _visible = !_visible),
                      icon: Icon(
                        _visible
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                  ],
                );
              },
            ),
            Text(
              'Partner API token (demo). Encrypted by flutter_secure_storage: '
              'Android Keystore / iOS Keychain, never in SharedPreferences.',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
