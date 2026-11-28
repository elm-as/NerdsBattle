import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../data/kid_ad_content.dart';
import 'premium_pass_modal.dart';

/// Encart éducatif court de 5 secondes, respectueux des élèves et sans pisteurs.
class KidAdDialog extends StatefulWidget {
  const KidAdDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black54,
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
    return Dialog(
      backgroundColor: AppPalette.panelRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppPalette.border, width: 1.5),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppPalette.canvas,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppPalette.border),
                    ),
                    child: Text(
                      _ad.category.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.label.copyWith(fontSize: 10, color: AppPalette.inkSoft),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppPalette.warningSurface,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppPalette.duoYellow),
                  ),
                  child: Text(
                    _secondsLeft > 0 ? '${_secondsLeft}s' : 'Prêt',
                    style: AppTypography.number.copyWith(color: AppPalette.gold, fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Center(
              child: Container(
                width: 68,
                height: 68,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppPalette.warningSurface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppPalette.gold, width: 1.5),
                ),
                child: Icon(_ad.icon, color: AppPalette.gold, size: 34),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _ad.title,
              textAlign: TextAlign.center,
              style: AppTypography.title.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 6),
            Text(
              _ad.tagline,
              textAlign: TextAlign.center,
              style: AppTypography.label.copyWith(color: AppPalette.duoGreen),
            ),
            const SizedBox(height: 10),
            Text(
              _ad.message,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 20),
            PressableButton(
              label: _canSkip ? 'Continuer' : 'Patientez ($_secondsLeft s)',
              tone: _canSkip ? PressableTone.move : PressableTone.panel,
              onPressed: _canSkip ? () => Navigator.of(context).pop() : null,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _openPremiumModal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.workspace_premium_rounded, color: AppPalette.gold, size: 16),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Activer le Pass Sans Pub à vie',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.label.copyWith(color: AppPalette.gold, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
