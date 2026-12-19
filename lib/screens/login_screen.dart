import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/auth/auth_cubit.dart';
import '../blocs/auth/auth_state.dart';
import '../models/tour.dart';
import '../providers/settings_provider.dart';
import '../utils/snack.dart';
import '../widgets/tour_art.dart';
import 'home_shell.dart';
import 'home_tab.dart';

/// LW12: BlocConsumer = BlocListener (SnackBar on error, navigation on
/// success) + BlocBuilder (spinner in the button while loading).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const _heroTour = Tour(
    id: 4,
    title: 'Steppe Trails',
    region: 'Kazakhstan',
    category: TourCategory.mountains,
    days: 1,
    price: 0,
    rating: 5,
    reviews: 0,
    difficulty: 'Easy',
    lat: 0,
    lon: 0,
    weekdays: [6],
    groupSize: 10,
    description: '',
  );

  /// name@domain.tld: one "@", no spaces, a dot in the domain part.
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    // The old error must not cover the form or the button.
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthCubit>().login(_email.text, _password.text);
  }

  void _fillDemo() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    _email.text = AuthCubit.demoEmail;
    _password.text = AuthCubit.demoPassword;
  }

  /// "traveler@narxoz.kz" -> "Traveler"
  static String nameFromEmail(String email) {
    final part = email.split('@').first.split(RegExp(r'[._-]')).first;
    if (part.isEmpty) return 'Traveler';
    return part[0].toUpperCase() + part.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            showSnack(context, state.message, error: true);
          } else if (state is AuthSuccess) {
            final settings = context.read<SettingsProvider>();
            if (settings.userName.isEmpty) {
              settings.setUserName(nameFromEmail(state.email));
            }
            context.read<HomeTab>().value = HomeTab.explore;
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const HomeShell()),
            );
          }
        },
        builder: (context, state) {
          final loading = state is AuthLoading;
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 300,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const TourArt(tour: _heroTour),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.55),
                            ],
                          ),
                        ),
                      ),
                      const Positioned(
                        left: 24,
                        right: 24,
                        bottom: 26,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.terrain_rounded,
                                  color: Colors.white,
                                  size: 30,
                                ),
                                SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'Steppe Trails',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 30,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Tours, canyons and mountain lakes of Kazakhstan',
                              style: TextStyle(
                                color: Colors.white,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                sliver: SliverToBoxAdapter(
                  child: Form(
                    key: _formKey,
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Welcome',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Log in to book your trip',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 24),
                          TextFormField(
                            key: const ValueKey('emailField'),
                            controller: _email,
                            enabled: !loading,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autocorrect: false,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                            validator: (v) =>
                                _emailPattern.hasMatch(v?.trim() ?? '')
                                ? null
                                : 'Enter a valid email',
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const ValueKey('passwordField'),
                            controller: _password,
                            enabled: !loading,
                            obscureText: _hidePassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                              ),
                              suffixIcon: IconButton(
                                tooltip: _hidePassword
                                    ? 'Show password'
                                    : 'Hide password',
                                onPressed: () => setState(
                                  () => _hidePassword = !_hidePassword,
                                ),
                                icon: Icon(
                                  _hidePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            validator: (v) => (v == null || v.length < 6)
                                ? 'At least 6 characters'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          // Demo hint (tap fills the form), then the button.
                          Material(
                            color: scheme.primaryContainer.withValues(
                              alpha: 0.5,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              key: const ValueKey('demoHint'),
                              borderRadius: BorderRadius.circular(14),
                              onTap: loading ? null : _fillDemo,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline_rounded,
                                      color: scheme.primary,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Demo: ${AuthCubit.demoEmail} / '
                                            '${AuthCubit.demoPassword}',
                                          ),
                                          Text(
                                            'Tap to fill in',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            key: const ValueKey('loginButton'),
                            onPressed: loading ? null : _submit,
                            child: loading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : const Text('Log in'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
