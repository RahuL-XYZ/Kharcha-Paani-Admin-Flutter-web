import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme.dart';
import '../../core/firebase_config.dart';
import '../../core/formatting.dart';
import '../../core/widgets.dart';
import '../auth/auth.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).asData?.value;
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionTitle(
                'Appearance & Theme',
                subtitle: 'Customize admin panel interface styling',
              ),
              const SizedBox(height: 16),
              ResponsiveGrid(
                minWidth: 230,
                maxColumns: 2,
                children: [
                  for (final (mode, title, subtitle, icon) in const [
                    (
                      ThemeMode.light,
                      'Light Theme',
                      'White and slate',
                      LucideIcons.sun,
                    ),
                    (
                      ThemeMode.dark,
                      'Dark Obsidian',
                      'High contrast dark theme',
                      LucideIcons.moon,
                    ),
                  ])
                    Semantics(
                      selected: (mode == ThemeMode.dark) == isDark,
                      child: OutlinedButton(
                        style: (mode == ThemeMode.dark) == isDark
                            ? OutlinedButton.styleFrom(
                                backgroundColor: scheme.primaryContainer,
                                side: BorderSide(color: scheme.primary),
                              )
                            : null,
                        onPressed: () =>
                            ref.read(themeProvider.notifier).set(mode),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: RecordIdentity(
                            leading: IconTile(child: Icon(icon)),
                            title: title,
                            subtitle: subtitle,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionTitle(
                'Administrator Profile',
                subtitle: 'Currently active authenticated session',
              ),
              const SizedBox(height: 16),
              ResponsiveGrid(
                minWidth: 235,
                maxColumns: 2,
                children: [
                  DetailField('Admin Email', label(session?.email)),
                  DetailField(
                    'Account UID',
                    label(session?.uid),
                    monospace: true,
                  ),
                  DetailField(
                    'Admin Custom Claim',
                    session?.isAdmin == true ? 'admin: true' : '—',
                  ),
                  const DetailField('Auth Provider', 'Firebase Authentication'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionTitle(
                'Application Architecture',
                subtitle: 'Environment and build diagnostics',
              ),
              SizedBox(height: 16),
              ResponsiveGrid(
                minWidth: 235,
                maxColumns: 2,
                children: [
                  DetailField('Application Name', 'Kharcha Paani Admin Portal'),
                  DetailField(
                    'Companion Client',
                    'Kharcha Paani (Flutter Mobile App)',
                  ),
                  DetailField('Admin Panel Version', '1.0.0 · Flutter Web'),
                  DetailField(
                    'Firebase Environment',
                    useEmulators ? 'Local emulators' : 'Configured web app',
                  ),
                  DetailField('Firestore Access', 'Read-only portal'),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
