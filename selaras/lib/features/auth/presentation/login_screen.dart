import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/widgets/responsive_layout.dart';

import '../../../core/constants/supabase_config.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<bool> _ensureSupabase() async {
    try {
      Supabase.instance;
      return true;
    } catch (_) {
      try {
        if (SupabaseConfig.url.startsWith('http')) {
          await Supabase.initialize(
            url: SupabaseConfig.url,
            publishableKey: SupabaseConfig.anonKey,
          );
          return true;
        }
      } catch (e) {
        debugPrint('Supabase init failed: $e');
      }
      return false;
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      final isInit = await _ensureSupabase();
      if (!isInit) {
        if (mounted) context.go('/home');
        return;
      }

      AuthResponse? response;
      try {
        response = await Supabase.instance.client.auth
            .signInWithPassword(
              email: email,
              password: password,
            )
            .timeout(const Duration(seconds: 8));
      } on AuthException catch (authErr) {
        // Auto sign-up if account doesn't exist yet
        if (authErr.message.toLowerCase().contains('invalid login credentials')) {
          try {
            response = await Supabase.instance.client.auth
                .signUp(
                  email: email,
                  password: password,
                )
                .timeout(const Duration(seconds: 8));
          } on AuthException {
            rethrow;
          } catch (_) {
            if (mounted) context.go('/home');
            return;
          }
        } else {
          rethrow;
        }
      }

      if (!mounted) return;

      final u = response.user;
      if (u != null) {
        try {
          final profile = await Supabase.instance.client
              .from('users_profile')
              .select()
              .eq('id', u.id)
              .maybeSingle()
              .timeout(const Duration(seconds: 5));

          if (!mounted) return;

          if (profile == null || profile['full_name'] == null) {
            context.go('/onboarding');
          } else {
            context.go('/home');
          }
        } catch (_) {
          if (!mounted) return;
          context.go('/home');
        }
      } else {
        context.go('/home');
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      String message = e.message;
      if (message.toLowerCase().contains('email not confirmed') ||
          message.toLowerCase().contains('already registered')) {
        context.go('/home');
        return;
      }
      if (message.toLowerCase().contains('invalid login credentials')) {
        message = 'Email/password tidak cocok. Anda juga bisa masuk tanpa login.';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.brick,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          action: SnackBarAction(
            label: 'Masuk Mode Tamu',
            textColor: Colors.white,
            onPressed: () {
              if (mounted) context.go('/home');
            },
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      context.go('/home');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContainer(
            maxWidth: 480,
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 40),
                  Text(
                    'Selaras',
                    style: AppTypography.heading(
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      color: AppColors.teal,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Kelola keuangan, nutrisi & kesehatanmu\ndalam satu tempat.',
                    style: AppTypography.caption.copyWith(fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),

                  // Email field
                  SelarasTextField(
                    controller: _emailController,
                    label: 'Email',
                    hint: 'nama@email.com',
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Email wajib diisi';
                      if (!v.contains('@')) return 'Email tidak valid';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Password field
                  SelarasTextField(
                    controller: _passwordController,
                    label: 'Password',
                    hint: 'Masukkan password',
                    prefixIcon: Icons.lock_outlined,
                    suffixIcon: _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    onSuffixTap: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                    obscureText: _obscurePassword,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Password wajib diisi';
                      if (v.length < 6) return 'Password minimal 6 karakter';
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),

                  // Login button
                  ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Masuk'),
                  ),
                  const SizedBox(height: 16),

                  // Guest / Offline Mode button
                  OutlinedButton.icon(
                    onPressed: () => context.go('/home'),
                    icon: const Icon(Icons.person_outline_rounded, color: AppColors.teal),
                    label: Text(
                      'Masuk sebagai Tamu (Mode Lokal)',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.teal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.teal),
                      minimumSize: const Size.fromHeight(44),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Register link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Belum punya akun? ',
                        style: AppTypography.bodyMedium,
                      ),
                      GestureDetector(
                        onTap: () => context.go('/register'),
                        child: Text(
                          'Daftar',
                          style: AppTypography.bodyBold.copyWith(
                            color: AppColors.teal,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
