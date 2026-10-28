import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../logic/auth_providers.dart';

enum _AuthMode { signIn, signUp }

/// Écran d'authentification gamifié style Duolingo avec coach NerdOwi et mode invité.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  var _mode = _AuthMode.signIn;
  var _isBusy = false;
  var _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _runAuthAction(Future<void> Function() action) async {
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _errorMessage = describeAuthError(error));
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _handleEmailSubmit() {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty) {
      setState(() => _errorMessage = 'Veuillez renseigner votre adresse e-mail.');
      return;
    }
    if (password.length < 6) {
      setState(() => _errorMessage = 'Mot de passe trop court (6 caractères minimum).');
      return;
    }

    final repository = ref.read(authRepositoryProvider);
    _runAuthAction(() => _mode == _AuthMode.signIn
        ? repository.signInWithEmail(email: email, password: password)
        : repository.signUpWithEmail(email: email, password: password));
  }

  void _handleGoogleSignIn() {
    _runAuthAction(ref.read(authRepositoryProvider).signInWithGoogle);
  }

  void _handleGuestMode() {
    ref.read(guestModeProvider.notifier).enableGuestMode();
  }


  void _handleModeToggle() {
    setState(() {
      _mode = _mode == _AuthMode.signIn ? _AuthMode.signUp : _AuthMode.signIn;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          children: [
            const SizedBox(height: 12),
            _buildMascotHeader(),
            const SizedBox(height: 28),
            _buildForm(),
          ],
        ),
      ),
    );
  }

  Widget _buildMascotHeader() {
    final isSignIn = _mode == _AuthMode.signIn;
    return Column(
      children: [
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppPalette.duoGreen.withValues(alpha: 0.18),
            border: Border.all(color: AppPalette.duoGreen, width: 2.5),
            boxShadow: const [
              BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 4)),
            ],
          ),
          alignment: Alignment.center,
          child: const Text('🦉', style: TextStyle(fontSize: 40)),
        ),
        const SizedBox(height: 16),
        Text(
          'NERDSBATTLE',
          style: AppTypography.label.copyWith(
            color: AppPalette.duoGreen,
            fontSize: 12,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          isSignIn ? 'Reprends la partie !' : 'Ouvre ton premier coup !',
          style: AppTypography.display.copyWith(fontSize: 26, fontWeight: FontWeight.w900),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          'Défie tes camarades, révise ton bac et grimpe les ligues.',
          style: AppTypography.body.copyWith(fontSize: 14),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildForm() {
    final isSignIn = _mode == _AuthMode.signIn;
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
              hintText: 'Adresse e-mail',
              prefixIcon: Icon(Icons.mail_outline_rounded, color: AppPalette.inkMute),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            autofillHints: const [AutofillHints.password],
            decoration: InputDecoration(
              hintText: 'Mot de passe (6 caractères min.)',
              prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppPalette.inkMute),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: AppPalette.inkMute,
                  size: 20,
                ),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            onSubmitted: (_) => _handleEmailSubmit(),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 14),
            _buildErrorCard(_errorMessage!),
          ],
          const SizedBox(height: 22),
          PressableButton(
            label: isSignIn ? 'Se connecter' : 'Créer mon compte',
            tone: PressableTone.green,
            isLoading: _isBusy,
            onPressed: _handleEmailSubmit,
          ),
          const SizedBox(height: 12),
          PressableButton(
            label: 'Tester en mode invité 🚀',
            tone: PressableTone.blue,
            onPressed: _isBusy ? null : _handleGuestMode,
          ),
          const SizedBox(height: 12),
          PressableButton(
            label: 'Continuer avec Google',
            tone: PressableTone.panel,
            onPressed: _isBusy ? null : _handleGoogleSignIn,
          ),
          const SizedBox(height: 18),
          TextButton(
            onPressed: _handleModeToggle,
            child: Text(
              isSignIn ? 'Pas encore de compte ? Inscris-toi' : 'Déjà inscrit ? Connecte-toi',
              style: AppTypography.body.copyWith(
                color: AppPalette.duoGreen,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(String error) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF38161A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppPalette.duoRed, width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppPalette.duoRed, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              error,
              style: AppTypography.body.copyWith(
                color: AppPalette.duoRed,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
