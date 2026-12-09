import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app/app.dart';
import 'app/theme.dart';
import 'core/firebase_config.dart';
import 'core/portal_errors.dart';
import 'core/widgets.dart';
import 'features/auth/auth.dart';
import 'features/auth/auth_pages.dart';

void main() {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  if (useEmulators) binding.ensureSemantics();
  usePathUrlStrategy();
  runApp(
    _Bootstrap(
      firebase: initializeFirebase().timeout(const Duration(seconds: 35)),
    ),
  );
}

class _Bootstrap extends StatelessWidget {
  const _Bootstrap({required this.firebase});

  final Future<FirebaseAuth?> firebase;

  @override
  Widget build(BuildContext context) => FutureBuilder<FirebaseAuth?>(
    future: firebase,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.done &&
          !snapshot.hasError) {
        return ProviderScope(
          retry: (_, _) => null,
          overrides: [
            authGatewayProvider.overrideWithValue(AuthGateway(snapshot.data)),
          ],
          child: const PortalApp(),
        );
      }
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        builder: (_, _) => StandalonePanel(
          child: snapshot.hasError
              ? StatusMessage(
                  title: 'Could Not Connect to Firebase',
                  message: snapshot.error is TimeoutException
                      ? 'Firebase is taking too long to respond. Check your connection and reload.'
                      : portalError(
                          snapshot.error!,
                          fallback: 'Check the Firebase web configuration and reload.',
                        ),
                )
              : const StatusMessage(
                  title: 'Starting Kharcha Paani…',
                  loading: true,
                ),
        ),
      );
    },
  );
}
