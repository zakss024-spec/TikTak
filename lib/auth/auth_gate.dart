import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.child});

  final Widget child;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final StreamSubscription<AuthState> _authSubscription;
  bool _signedIn = Supabase.instance.client.auth.currentSession != null;

  @override
  void initState() {
    super.initState();
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((event) {
      if (!mounted) return;
      setState(() => _signedIn = event.session != null);
    });
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_signedIn) return widget.child;
    return const TikTakAuthPage();
  }
}

class TikTakAuthPage extends StatefulWidget {
  const TikTakAuthPage({super.key});

  @override
  State<TikTakAuthPage> createState() => _TikTakAuthPageState();
}

class _TikTakAuthPageState extends State<TikTakAuthPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _username = TextEditingController();
  final _displayName = TextEditingController();
  bool _isSignUp = false;
  bool _loading = false;
  bool _hidePassword = true;

  SupabaseClient get _client => Supabase.instance.client;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _username.dispose();
    _displayName.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    final username = _username.text.trim().toLowerCase();

    if (email.isEmpty || password.isEmpty ||
        (_isSignUp && (username.length < 3 || _displayName.text.trim().isEmpty))) {
      _message('Lengkapi semua kolom terlebih dahulu.');
      return;
    }
    if (_isSignUp && !RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(username)) {
      _message('Username 3–24 karakter: huruf kecil, angka, atau garis bawah.');
      return;
    }
    if (password.length < 8) {
      _message('Kata sandi minimal 8 karakter.');
      return;
    }

    setState(() => _loading = true);
    try {
      if (_isSignUp) {
        final result = await _client.auth.signUp(
          email: email,
          password: password,
          data: {
            'username': username,
            'display_name': _displayName.text.trim(),
          },
        );
        if (result.session == null && mounted) {
          _message('Akun dibuat. Periksa email untuk verifikasi sebelum masuk.');
        }
      } else {
        await _client.auth.signInWithPassword(email: email, password: password);
      }
    } on AuthException catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message('Terjadi kendala koneksi. Coba lagi nanti.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF252A31),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF08090D);
    const mint = Color(0xFFB9F5E5);

    return Scaffold(
      backgroundColor: ink,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 24),
                  const Icon(Icons.play_circle_fill_rounded, size: 58, color: mint),
                  const SizedBox(height: 18),
                  const Text(
                    'TikTak',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: -1.5),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isSignUp ? 'Buat akun dan mulai berbagi.' : 'Temukan cerita dari seluruh dunia.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white60, fontSize: 14),
                  ),
                  const SizedBox(height: 34),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF11151B),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _isSignUp ? 'Daftar TikTak' : 'Selamat datang kembali',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 20),
                        if (_isSignUp) ...[
                          _field(_displayName, 'Nama tampilan', Icons.badge_outlined),
                          const SizedBox(height: 12),
                          _field(_username, 'Username', Icons.alternate_email_rounded),
                          const SizedBox(height: 12),
                        ],
                        _field(_email, 'Email', Icons.mail_outline_rounded, keyboard: TextInputType.emailAddress),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _password,
                          obscureText: _hidePassword,
                          decoration: InputDecoration(
                            hintText: 'Kata sandi (minimal 8 karakter)',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _hidePassword = !_hidePassword),
                              icon: Icon(_hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            ),
                            filled: true,
                            fillColor: const Color(0xFF080B10),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _loading ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: mint,
                            foregroundColor: ink,
                            minimumSize: const Size.fromHeight(52),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          child: _loading
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                              : Text(_isSignUp ? 'Buat akun' : 'Masuk', style: const TextStyle(fontWeight: FontWeight.w800)),
                        ),
                        const SizedBox(height: 14),
                        TextButton(
                          onPressed: _loading ? null : () => setState(() => _isSignUp = !_isSignUp),
                          child: Text(
                            _isSignUp ? 'Sudah punya akun? Masuk' : 'Belum punya akun? Daftar',
                            style: const TextStyle(color: mint, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Dengan melanjutkan, gunakan TikTak secara aman dan hormati privasi serta hak kreator lain.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white38, fontSize: 11, height: 1.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String hint,
    IconData icon, {
    TextInputType keyboard = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      textCapitalization: TextCapitalization.none,
      autocorrect: false,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: const Color(0xFF080B10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }
}
