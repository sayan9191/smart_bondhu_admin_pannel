import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:smartbandhu_admin/core/config/app_config.dart';
import 'package:smartbandhu_admin/core/network/api_client.dart';
import 'package:smartbandhu_admin/core/session/admin_session.dart';
import 'package:smartbandhu_admin/core/theme/app_theme.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/features/auth/login_page.dart';
import 'package:smartbandhu_admin/shell/admin_shell_page.dart';
import 'package:smartbandhu_admin/widgets/admin_splash_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Safety net: if any screen throws while building/laying out, show a
  // readable message instead of a blank grey box (release ErrorWidget).
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: const Color(0xFFF7F7F7),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 40),
              SizedBox(height: 12),
              Text(
                'Something went wrong showing this section.\nPull down to refresh, or go back and try again.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  };
  AppConfig.initSync();
  runApp(const _BootstrapApp());
}

class _BootstrapApp extends StatefulWidget {
  const _BootstrapApp();

  @override
  State<_BootstrapApp> createState() => _BootstrapAppState();
}

class _BootstrapAppState extends State<_BootstrapApp> {
  final _session = AdminSession();
  AdminApi? _api;
  Future<void>? _bootFuture;
  int _bootAttempt = 0;

  @override
  void initState() {
    super.initState();
    _bootFuture = _bootstrap();
  }

  Future<void> _bootstrap() async {
    await AppConfig.init().timeout(const Duration(seconds: 5));
    await _session.restore();
    final api = _api = AdminApi(ApiClient(_session));
    // The login page keeps checking when this one gets no answer in time.
    if (!_session.isLoggedIn &&
        !await api.serverHasLogin().timeout(const Duration(seconds: 8), onTimeout: () => true)) {
      _session.allowWithoutLogin();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      key: ValueKey(_bootAttempt),
      future: _bootFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done && !snapshot.hasError) {
          if (kDebugMode) {
            debugPrint('SmartBondhu Admin API → ${AppConfig.apiBaseUrl}');
          }
          return SmartBondhuAdminApp(api: _api!, session: _session);
        }

        if (snapshot.hasError) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: Colors.red),
                      const SizedBox(height: 16),
                      const Text(
                        'The app could not start. Check your internet connection and try again.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: () {
                          setState(() {
                            _bootAttempt++;
                            _bootFuture = _bootstrap();
                          });
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return const AdminSplashView();
      },
    );
  }
}

class SmartBondhuAdminApp extends StatelessWidget {
  const SmartBondhuAdminApp({super.key, required this.api, required this.session});

  final AdminApi api;
  final AdminSession session;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => MaterialApp(
        // A new key also closes any page opened on top when the session ends.
        key: ValueKey(session.isLoggedIn),
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: session.isLoggedIn
            ? AdminShellPage(api: api, onLogout: session.token == null ? null : session.end)
            : LoginPage(api: api, session: session),
      ),
    );
  }
}
