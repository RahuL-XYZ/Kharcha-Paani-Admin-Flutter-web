import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme.dart';
import '../../core/portal_errors.dart';
import '../../core/widgets.dart';
import 'auth.dart';

class ThemeButton extends ConsumerWidget {
  const ThemeButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IconButton.outlined(
      tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
      onPressed: () => ref
          .read(themeProvider.notifier)
          .set(isDark ? ThemeMode.light : ThemeMode.dark),
      icon: Icon(isDark ? LucideIcons.sun : LucideIcons.moon, size: 17),
    );
  }
}

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _reveal = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = ref.read(authGatewayProvider);
    if (_busy || !auth.configured || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await auth.signIn(_email.text.trim(), _password.text);
      TextInput.finishAutofillContext();
    } on Object catch (error) {
      if (!mounted) return;
      setState(
        () => _error = portalError(
          error,
          fallback: 'Unable to sign in. Please try again.',
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final configured = ref.watch(authGatewayProvider).configured;
    final theme = Theme.of(context);
    return Scaffold(
      body: Stack(
        children: [
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 72, 16, 36),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 448),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: emerald,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [
                          BoxShadow(color: Color(0x50059669), blurRadius: 12),
                        ],
                      ),
                      child: const Icon(
                        LucideIcons.wallet,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('Kharcha Paani', style: theme.textTheme.headlineSmall),
                    Text(
                      'Admin Portal Authentication',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 32),
                    Panel(
                      padding: const EdgeInsets.all(28),
                      child: Form(
                        key: _form,
                        child: AutofillGroup(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (!configured)
                                const _LoginNotice(
                                  message: 'Firebase web configuration is required to sign in.',
                                  icon: LucideIcons.info,
                                ),
                              if (_error != null)
                                _LoginNotice(
                                  message: _error!,
                                  icon: LucideIcons.circleAlert,
                                ),
                              TextFormField(
                                controller: _email,
                                enabled: configured && !_busy,
                                keyboardType: TextInputType.emailAddress,
                                autofillHints: const [
                                  AutofillHints.username,
                                  AutofillHints.email,
                                ],
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Email Address',
                                  hintText: 'admin@kharchapaani.com',
                                  prefixIcon: Icon(LucideIcons.mail, size: 17),
                                ),
                                validator: (value) =>
                                    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                        .hasMatch(value?.trim() ?? '')
                                    ? null
                                    : 'Please enter a valid email address',
                              ),
                              const SizedBox(height: 18),
                              TextFormField(
                                controller: _password,
                                enabled: configured && !_busy,
                                obscureText: !_reveal,
                                autocorrect: false,
                                enableSuggestions: false,
                                autofillHints: const [AutofillHints.password],
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  prefixIcon: const Icon(
                                    LucideIcons.lockKeyhole,
                                    size: 17,
                                  ),
                                  suffixIcon: IconButton(
                                    tooltip: _reveal
                                        ? 'Hide password'
                                        : 'Show password',
                                    onPressed: !configured || _busy
                                        ? null
                                        : () => setState(
                                            () => _reveal = !_reveal,
                                          ),
                                    icon: Icon(
                                      _reveal
                                          ? LucideIcons.eyeOff
                                          : LucideIcons.eye,
                                      size: 17,
                                    ),
                                  ),
                                ),
                                validator: (value) => (value?.length ?? 0) < 6
                                    ? 'Password must be at least 6 characters'
                                    : null,
                              ),
                              const SizedBox(height: 24),
                              FilledButton.icon(
                                onPressed: configured && !_busy
                                    ? _submit
                                    : null,
                                icon: _busy
                                    ? const SizedBox.square(
                                        dimension: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(LucideIcons.logIn, size: 17),
                                label: Text(
                                  _busy ? 'Signing in…' : 'Sign In as Admin',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Restricted to authorized administrators.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Positioned(top: 16, right: 18, child: ThemeButton()),
        ],
      ),
    );
  }
}

class _LoginNotice extends StatelessWidget {
  const _LoginNotice({required this.message, required this.icon});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(icon, size: 16, color: colors.onErrorContainer),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(color: colors.onErrorContainer),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StandalonePanel extends StatelessWidget {
  const StandalonePanel({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 448),
          child: SizedBox(
            width: 448,
            child: Panel(padding: EdgeInsets.zero, child: child),
          ),
        ),
      ),
    ),
  );
}

class SessionPage extends ConsumerWidget {
  const SessionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return StandalonePanel(
      child: session.hasError
          ? StatusMessage(
              title: 'Could Not Verify Access',
              message: portalError(
                session.error!,
                fallback: 'Please retry the session check or sign out.',
              ),
              icon: LucideIcons.shieldAlert,
              action: Wrap(
                spacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () => ref.invalidate(sessionProvider),
                    child: const Text('Try Again'),
                  ),
                  TextButton(
                    onPressed: () => signOut(context, ref),
                    child: const Text('Sign Out'),
                  ),
                ],
              ),
            )
          : const StatusMessage(
              title: 'Verifying administrative credentials…',
              loading: true,
            ),
    );
  }
}

class UnauthorizedPage extends ConsumerWidget {
  const UnauthorizedPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider).asData?.value;
    return StandalonePanel(
      child: StatusMessage(
        title: 'Administrator Access Required',
        message:
            'Your session for ${user?.email ?? 'this account'} needs the admin: true custom claim. Contact a project administrator for access.',
        icon: LucideIcons.shieldAlert,
        action: FilledButton.icon(
          onPressed: () => signOut(context, ref),
          icon: const Icon(LucideIcons.logOut, size: 16),
          label: const Text('Sign Out'),
        ),
      ),
    );
  }
}

Future<void> signOut(BuildContext context, WidgetRef ref) async {
  try {
    await ref.read(authGatewayProvider).signOut();
  } on Object catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            portalError(
              error,
              fallback: 'Could not sign out. Please try again.',
            ),
          ),
        ),
      );
    }
  }
}
