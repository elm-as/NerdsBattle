import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_dialog_shell.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../design_system/widgets/progress_widgets.dart';
import '../data/kid_ad_content.dart';
import 'premium_pass_modal.dart';

/// Encart éducatif court de 5 secondes, respectueux des élèves et sans pisteurs.
class KidAdDialog extends StatefulWidget {
  const KidAdDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showAppDialog<void>(
      context,
      barrierDismissible: false,
      builder: (_) => const KidAdDialog(),
    );
  }

  @override
  State<KidAdDialog> createState() => _KidAdDialogState();
}

class _KidAdDialogState extends State<KidAdDialog> {
  late final KidAdContent _ad;
  Timer? _timer;
  int _secondsLeft = 5;

  @override
  void initState() {
    super.initState();
    final ads = KidAdContent.sampleAds;
    _ad = ads[Random().nextInt(ads.length)];

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
        return;
      }
      setState(() => _secondsLeft--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  bool get _canSkip => _secondsLeft <= 2;

  void _openPremiumModal() {
    final navigator = Navigator.of(context);
    navigator.pop();
    PremiumPassModal.show(navigator.context);
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogShell(
      eyebrow: 'Pause éducative • ${_ad.category}',
      icon: _ad.icon,
      accent: AppPalette.duoBlue,
      showClose: false,
      children: [
        Text(
          _ad.tagline.toUpperCase(),
          textAlign: TextAlign.center,
          style: AppTypography.label.copyWith(color: AppPalette.duoGreen, fontSize: 10.5),
        ),
        const SizedBox(height: 6),
        AppDialogHeadline(title: _ad.title, message: _ad.message),
        const SizedBox(height: 18),
        AnimatedProgressBar(
          progress: (5 - _secondsLeft) / 5,
          color: AppPalette.duoBlue,
          height: 6,
        ),
        const SizedBox(height: 14),
        PressableButton(
          label: _canSkip ? 'Continuer' : 'Patiente ($_secondsLeft s)',
          tone: _canSkip ? PressableTone.green : PressableTone.panel,
          onPressed: _canSkip ? () => Navigator.of(context).pop() : null,
        ),
        const SizedBox(height: 6),
        TextButton.icon(
          onPressed: _openPremiumModal,
          icon: const Icon(Icons.workspace_premium_rounded, color: AppPalette.duoYellow, size: 16),
          label: Text(
            'Plus de pause : Pass Sans Pub',
            style: AppTypography.label.copyWith(color: AppPalette.duoYellowShadow, fontSize: 11),
          ),
        ),
      ],
    );
  }
}
