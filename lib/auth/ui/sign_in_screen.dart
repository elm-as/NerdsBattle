import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_brand_assets.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../design_system/widgets/responsive_content_frame.dart';
import '../logic/auth_providers.dart';

enum _AuthMode { signIn, signUp }

/// Écran d'authentification NerdsBattle avec mode invité, création de compte et redirection `?next=`.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({
    super.key,
    this.initialSignUp = false,
    this.nextPath,
  });

  final bool initialSignUp;
  final String? nextPath;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late _AuthMode _mode;
  var _isBusy = false;
  var _obscurePassword = true;
  String? _errorMessage;
  String? _infoMessage;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialSignUp ? _AuthMode.signUp : _AuthMode.signIn;
  }

  @override
  void didUpdateWidget(covariant SignInScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSignUp != widget.initialSignUp) {
      _mode = widget.initialSignUp ? _AuthMode.signUp : _AuthMode.signIn;
      _errorMessage = null;
      _infoMessage = null;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _runAuthAction(Future<void> Function() action) async {
    setState(() {
      _isBusy = true;
      _errorMessage = null;
      _infoMessage = null;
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
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (_mode == _AuthMode.signUp && name.isEmpty) {
      setState(() => _errorMessage = 'Renseigne ton prénom ou pseudo.');
      return;
    }
    if (email.isEmpty) {
      setState(() => _errorMessage = 'Veuillez renseigner votre adresse e-mail.');
      return;
    }
    if (password.length < 6) {
      setState(() => _errorMessage = 'Mot de passe trop court (6 caractères minimum).');
      return;
    }

    final repository = ref.read(authRepositoryProvider);
    _runAuthAction(() async {
      if (_mode == _AuthMode.signIn) {
        await repository.signInWithEmail(email: email, password: password);
        return;
      }
      final hasImmediateSession = await repository.signUpWithEmail(
        email: email,
        password: password,
        name: name,
      );
      if (!hasImmediateSession && mounted) {
        setState(() {
          _infoMessage =
              'Compte créé ! Vérifie ta boîte mail pour confirmer ton adresse puis connecte-toi.';
          _mode = _AuthMode.signIn;
        });
      }
    });
  }

  void _handleForgotPassword() {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() {
        _errorMessage = 'Saisis d\'abord ton adresse e-mail ci-dessus pour réinitialiser ton mot de passe.';
      });
      return;
    }

    _runAuthAction(() async {
      await ref.read(authRepositoryProvider).resetPasswordForEmail(email);
      if (mounted) {
        setState(() {
          _infoMessage = 'Un e-mail de réinitialisation vient d\'être envoyé à $email.';
        });
      }
    });
  }

  void _handleGoogleSignIn() {
    _runAuthAction(ref.read(authRepositoryProvider).signInWithGoogle);
  }

  void _handleDismissToHome() => context.go('/');

  void _handleModeToggle() {
    setState(() {
      _mode = _mode == _AuthMode.signIn ? _AuthMode.signUp : _AuthMode.signIn;
      _errorMessage = null;
      _infoMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: ResponsiveContentFrame(
          maxWidth: 480,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            children: [
              const SizedBox(height: 8),
              _buildBrandHeader(),
              const SizedBox(height: 24),
              _buildForm(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBrandHeader() {
    final isSignIn = _mode == _AuthMode.signIn;
    return Column(
      children: [
        const BrandLogo(size: 56),
        const SizedBox(height: 16),
        Text(
          isSignIn ? 'Bon retour !' : 'Rejoins l\'Arène',
          style: AppTypography.display.copyWith(fontSize: 25, fontWeight: FontWeight.w800),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          'Révise tes cours et affronte ta ligue nationale.',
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
          if (!isSignIn) ...[
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.givenName, AutofillHints.username],
              decoration: const InputDecoration(
                hintText: 'Ton prénom ou pseudo (ex: Kouamé)',
                prefixIcon: Icon(Icons.person_outline_rounded, color: AppPalette.inkMute),
              ),
            ),
            const SizedBox(height: 12),
          ],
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
          if (isSignIn)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _isBusy ? null : _handleForgotPassword,
                child: Text(
                  'Mot de passe oublié ?',
                  style: AppTypography.body.copyWith(
                    color: AppPalette.duoBlue,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          if (_infoMessage != null) ...[
            const SizedBox(height: 12),
            _AuthStatusBanner(text: _infoMessage!, isError: false),
          ],
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            _AuthStatusBanner(text: _errorMessage!, isError: true),
          ],
          const SizedBox(height: 20),
          PressableButton(
            label: isSignIn ? 'Se connecter' : 'Créer mon compte',
            tone: PressableTone.green,
            isLoading: _isBusy,
            onPressed: _handleEmailSubmit,
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: _isBusy ? null : _handleGoogleSignIn,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppPalette.ink,
              backgroundColor: AppPalette.panelRaised,
              side: const BorderSide(color: AppPalette.border),
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: Text(
              'Continuer avec Google',
              style: AppTypography.button.copyWith(color: AppPalette.ink, fontSize: 14),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: TextButton(
                  onPressed: _isBusy ? null : _handleDismissToHome,
                  child: Text(
                    'Explorer sans compte',
                    style: AppTypography.body.copyWith(
                      color: AppPalette.inkSoft,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Flexible(
                child: TextButton(
                  onPressed: _handleModeToggle,
                  child: Text(
                    isSignIn ? 'Créer un compte' : 'Déjà inscrit ?',
                    style: AppTypography.body.copyWith(
                      color: AppPalette.duoGreen,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AuthStatusBanner extends StatelessWidget {
  const _AuthStatusBanner({required this.text, required this.isError});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final surface = isError ? AppPalette.errorSurface : AppPalette.successSurface;
    final border = isError ? AppPalette.duoRed : AppPalette.duoGreen;
    final ink = isError ? AppPalette.duoRedShadow : AppPalette.duoGreenShadow;
    final icon = isError
        ? Icons.error_outline_rounded
        : Icons.check_circle_outline_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(icon, color: ink, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTypography.body.copyWith(color: ink, fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
