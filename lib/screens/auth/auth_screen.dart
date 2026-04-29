import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/user_model.dart';
import '../../providers/providers.dart';
import '../../utils/theme.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});
  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _emergencyCtrl = TextEditingController();
  String _gender = 'Male';
  bool _isLogin = true;
  bool _loading = false;
  bool _googleLoading = false;
  bool _obscure = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.listenManual(authStateProvider, (_, next) {
        next.whenData((user) async {
          if (user != null && mounted) {
            // Load profile from Firestore on every sign-in
            await ref.read(userProfileProvider.notifier).loadFromFirebase();
            if (mounted) Navigator.pushReplacementNamed(context, '/home');
          }
        });
      });
    });
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _emergencyCtrl.dispose();
    super.dispose();
  }

  String? _validate() {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty) return 'Please enter your email.';
    if (!email.contains('@') || !email.contains('.'))
      return 'Enter a valid email.';
    if (pass.isEmpty) return 'Please enter your password.';
    if (!_isLogin) {
      if (pass.length < 6) return 'Password must be at least 6 characters.';
      if (_nameCtrl.text.trim().isEmpty) return 'Please enter your name.';
      if (_ageCtrl.text.trim().isEmpty) return 'Please enter your age.';
    }
    return null;
  }

  Future<void> _submit() async {
    final err = _validate();
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final fb = ref.read(firebaseServiceProvider);
      if (_isLogin) {
        await fb.signInWithEmail(_emailCtrl.text.trim(), _passCtrl.text);
      } else {
        final cred = await fb.signUpWithEmail(
          _emailCtrl.text.trim(),
          _passCtrl.text,
        );
        await cred.user?.updateDisplayName(_nameCtrl.text.trim());
        // Save profile to Firestore immediately on signup
        final profile = UserProfile(
          uid: cred.user!.uid,
          name: _nameCtrl.text.trim(),
          age: int.tryParse(_ageCtrl.text.trim()) ?? 0,
          gender: _gender,
          email: _emailCtrl.text.trim(),
          emergencyContact: _emergencyCtrl.text.trim(),
        );
        await ref.read(userProfileProvider.notifier).save(profile);
      }
    } on Exception catch (e) {
      if (mounted)
        setState(() {
          _error = _friendlyError(e.toString());
          _loading = false;
        });
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Enter your email above first.');
      return;
    }
    try {
      await ref.read(firebaseServiceProvider).sendPasswordReset(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Reset link sent to $email'),
            backgroundColor: const Color(0xFF3DC47E),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } on Exception catch (e) {
      if (mounted) setState(() => _error = _friendlyError(e.toString()));
    }
  }

  Future<void> _googleSignIn() async {
    setState(() {
      _googleLoading = true;
      _error = null;
    });
    try {
      await ref.read(firebaseServiceProvider).signInWithGoogle();
      // Navigation handled by authStateProvider listener
    } on Exception catch (e) {
      if (mounted)
        setState(() {
          _error = _friendlyError(e.toString());
          _googleLoading = false;
        });
    }
  }

  String _friendlyError(String raw) {
    if (raw.contains('user-not-found') ||
        raw.contains('wrong-password') ||
        raw.contains('invalid-credential'))
      return 'Incorrect email or password.';
    if (raw.contains('email-already-in-use'))
      return 'An account with this email already exists.';
    if (raw.contains('weak-password'))
      return 'Password is too weak. Use at least 6 characters.';
    if (raw.contains('invalid-email')) return 'Invalid email address.';
    if (raw.contains('network-request-failed'))
      return 'No internet connection.';
    if (raw.contains('too-many-requests'))
      return 'Too many attempts. Try again later.';
    if (raw.contains('cancelled')) return 'Sign-in was cancelled.';
    return raw
        .replaceAll(RegExp(r'\[.*?\]'), '')
        .replaceAll('Exception:', '')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              // Logo
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7BAFD4), Color(0xFF3D7FB5)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x40000000),
                        blurRadius: 20,
                        spreadRadius: 2,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.health_and_safety_rounded,
                    color: Colors.white,
                    size: 44,
                  ),
                ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
              ),
              const SizedBox(height: 20),
              Center(
                child: ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [
                      Color(0xFF3D7FB5),
                      Color(0xFF7BAFD4),
                      Color(0xFF3D7FB5),
                    ],
                  ).createShader(bounds),
                  child: const Text(
                    'SimpLY',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3,
                    ),
                  ),
                ).animate().fadeIn(delay: 200.ms),
              ),
              Center(
                child: Text(
                  'AI Health Triage',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(letterSpacing: 2),
                ).animate().fadeIn(delay: 300.ms),
              ),
              const SizedBox(height: 40),
              // Tab toggle
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.kCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.kBorder, width: 1.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x26000000),
                      blurRadius: 12,
                      spreadRadius: 1,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    _tab(
                      'Sign In',
                      _isLogin,
                      () => setState(() {
                        _isLogin = true;
                        _error = null;
                      }),
                    ),
                    _tab(
                      'Sign Up',
                      !_isLogin,
                      () => setState(() {
                        _isLogin = false;
                        _error = null;
                      }),
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 400.ms),
              const SizedBox(height: 24),
              // Sign Up extra fields
              if (!_isLogin) ...[
                TextField(
                  controller: _nameCtrl,
                  style: const TextStyle(color: AppTheme.kTextPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(
                      Icons.person_outline,
                      color: AppTheme.kTextSecondary,
                    ),
                  ),
                  onChanged: (_) => setState(() => _error = null),
                ).animate().fadeIn(delay: 420.ms),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ageCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: AppTheme.kTextPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Age',
                          prefixIcon: Icon(
                            Icons.cake_outlined,
                            color: AppTheme.kTextSecondary,
                          ),
                        ),
                        onChanged: (_) => setState(() => _error = null),
                      ).animate().fadeIn(delay: 430.ms),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.kCard,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.kBorder),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _gender,
                            dropdownColor: AppTheme.kCard,
                            style: const TextStyle(
                              color: AppTheme.kTextPrimary,
                            ),
                            isExpanded: true,
                            items: ['Male', 'Female', 'Other']
                                .map(
                                  (g) => DropdownMenuItem(
                                    value: g,
                                    child: Text(g),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) => setState(() => _gender = v!),
                          ),
                        ),
                      ).animate().fadeIn(delay: 440.ms),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _emergencyCtrl,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: AppTheme.kTextPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Emergency Contact (WhatsApp no.)',
                    prefixIcon: Icon(
                      Icons.emergency_rounded,
                      color: AppTheme.kTextSecondary,
                    ),
                  ),
                  onChanged: (_) => setState(() => _error = null),
                ).animate().fadeIn(delay: 445.ms),
                const SizedBox(height: 12),
              ],
              // Email
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                style: const TextStyle(color: AppTheme.kTextPrimary),
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(
                    Icons.email_outlined,
                    color: AppTheme.kTextSecondary,
                  ),
                ),
                onChanged: (_) => setState(() => _error = null),
              ).animate().fadeIn(delay: 450.ms),
              const SizedBox(height: 12),
              // Password
              TextField(
                controller: _passCtrl,
                obscureText: _obscure,
                style: const TextStyle(color: AppTheme.kTextPrimary),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(
                    Icons.lock_outline,
                    color: AppTheme.kTextSecondary,
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppTheme.kTextSecondary,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                onChanged: (_) => setState(() => _error = null),
                onSubmitted: (_) => _submit(),
              ).animate().fadeIn(delay: 500.ms),

              // Forgot password — only on Sign In tab
              if (_isLogin)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _forgotPassword,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                    ),
                    child: const Text(
                      'Forgot Password?',
                      style: TextStyle(
                        color: AppTheme.kBlueDeep,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ).animate().fadeIn(delay: 520.ms),
              // Error
              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.kHigh.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppTheme.kHigh.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: AppTheme.kHigh,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            color: AppTheme.kHigh,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ).animate().shake(),
              ],
              const SizedBox(height: 24),
              // Submit button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _loading || _googleLoading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _isLogin ? 'Sign In' : 'Create Account',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ).animate().fadeIn(delay: 550.ms),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(child: Divider(color: AppTheme.kBorder)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'or',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  const Expanded(child: Divider(color: AppTheme.kBorder)),
                ],
              ),
              const SizedBox(height: 16),
              // Google Sign In
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: _loading || _googleLoading ? null : _googleSignIn,
                  icon: _googleLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.kAccent,
                          ),
                        )
                      : Image.asset('assets/images/google.png', height: 24),
                  label: Text(
                    _googleLoading ? 'Signing in...' : 'Continue with Google',
                    style: const TextStyle(
                      color: AppTheme.kTextPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.kBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ).animate().fadeIn(delay: 600.ms),
              const SizedBox(height: 32),
              Center(
                child: Text(
                  'For informational purposes only.\nAlways consult a qualified healthcare professional.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 11,
                    color: AppTheme.kTextMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: active ? AppTheme.kBlueDeep : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: active ? Colors.white : AppTheme.kTextSecondary,
              fontWeight: active ? FontWeight.w600 : FontWeight.normal,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}
