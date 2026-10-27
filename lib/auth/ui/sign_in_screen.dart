import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/board_pattern.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../logic/auth_providers.dart';

enum _AuthMode { signIn, signUp }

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
    final repository = ref.read(authRepositoryProvider);
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    _runAuthAction(() => _mode == _AuthMode.signIn
        ? repository.signInWithEmail(email: email, password: password)
        : repository.signUpWithEmail(email: email, password: password));
  }

  void _handleGoogleSignIn() {
    _runAuthAction(ref.read(authRepositoryProvider).signInWithGoogle);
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
      body: Stack(
        children: [
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 220,
            child: BoardPattern(color: Color(0x0FF0D9B5)),
          ),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 72, 24, 24),
              children: [
                _buildHeader(),
                const SizedBox(height: 40),
                _buildForm(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final isSignIn = _mode == _AuthMode.signIn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('NERDSBATTLE', style: AppTypography.label.copyWith(color: AppPalette.move)),
        const SizedBox(height: 12),
        Text(isSignIn ? 'Reprends la partie.' : 'Ouvre ton premier coup.',
            style: AppTypography.display),
        const SizedBox(height: 8),
        const Text('Révise en duel. Chaque bonne réponse est un coup gagné.',
            style: AppTypography.body),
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
            decoration: const InputDecoration(hintText: 'E-mail'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordController,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            decoration: const InputDecoration(hintText: 'Mot de passe'),
            onSubmitted: (_) => _handleEmailSubmit(),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(_errorMessage!, style: AppTypography.body.copyWith(color: AppPalette.loss)),
          ],
          const SizedBox(height: 24),
          PressableButton(
            label: isSignIn ? 'Se connecter' : 'Créer mon compte',
            isLoading: _isBusy,
            onPressed: _handleEmailSubmit,
          ),
          const SizedBox(height: 12),
          PressableButton(
            label: 'Continuer avec Google',
            tone: PressableTone.panel,
            onPressed: _isBusy ? null : _handleGoogleSignIn,
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: _handleModeToggle,
            child: Text(
              isSignIn ? 'Pas encore de compte ? Inscris-toi' : 'Déjà inscrit ? Connecte-toi',
              style: AppTypography.body.copyWith(color: AppPalette.moveLight),
            ),
          ),
        ],
      ),
    );
  }
}
