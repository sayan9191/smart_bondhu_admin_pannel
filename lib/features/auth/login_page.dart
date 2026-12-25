import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:smartbandhu_admin/core/app_error_mapper.dart';
import 'package:smartbandhu_admin/core/session/admin_session.dart';
import 'package:smartbandhu_admin/core/theme/app_theme.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/widgets/brand_logo.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.api, required this.session});

  final AdminApi api;
  final AdminSession session;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _hidden = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _openIfServerHasNoLogin();
  }

  /// Start-up skips this page for a server without admin login, but a slow
  /// connection can bring the user here anyway.
  Future<void> _openIfServerHasNoLogin() async {
    final hasLogin = await widget.api.serverHasLogin();
    if (mounted && !hasLogin) widget.session.allowWithoutLogin();
  }

  Future<void> _login() async {
    if (_busy) return;
    final email = _email.text.trim();
    if (email.isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Enter your email and password.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      await widget.session.start(await widget.api.login(email, _password.text));
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        widget.session.allowWithoutLogin();
        return;
      }
      error = AppErrorMapper.message(e);
    } catch (e) {
      error = AppErrorMapper.message(e);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: GreenBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    const BrandMark(size: 100),
                    const SizedBox(height: 16),
                    const BrandName(size: 34),
                    const SizedBox(height: 10),
                    const AdminBadge(),
                    const SizedBox(height: 28),
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24)),
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text('Log in', style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text(
                              'Use the same login as the admin page on your website.',
                              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 24),
                            TextField(
                              controller: _email,
                              enabled: !_busy,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              autofillHints: const [AutofillHints.username],
                              decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _password,
                              enabled: !_busy,
                              obscureText: _hidden,
                              autocorrect: false,
                              enableSuggestions: false,
                              autofillHints: const [AutofillHints.password],
                              onSubmitted: (_) => _login(),
                              decoration: InputDecoration(
                                labelText: 'Password',
                                border: const OutlineInputBorder(),
                                suffixIcon: IconButton(
                                  tooltip: _hidden ? 'Show password' : 'Hide password',
                                  onPressed: () => setState(() => _hidden = !_hidden),
                                  icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                ),
                              ),
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 16),
                              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                            ],
                            const SizedBox(height: 24),
                            FilledButton(
                              onPressed: _busy ? null : _login,
                              child: Text(_busy ? 'Please wait…' : 'Log in'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
