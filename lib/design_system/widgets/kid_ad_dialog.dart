import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import 'premium_pass_modal.dart';
import 'pressable_button.dart';
import '../../monetization/data/kid_ad_content.dart';

/// Dialogue publicitaire court de 5 secondes, respectueux des élèves et sans trackers.
class KidAdDialog extends StatefulWidget {
  const KidAdDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black87,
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
    Navigator.of(context).pop();
    PremiumPassModal.show(context);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppPalette.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppPalette.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppPalette.night,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppPalette.border),
                  ),
                  child: Text(
                    _ad.category.toUpperCase(),
                    style: AppTypography.label.copyWith(fontSize: 10, color: AppPalette.inkSoft),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppPalette.night,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _secondsLeft > 0 ? '${_secondsLeft}s' : 'Prêt',
                    style: AppTypography.number.copyWith(color: AppPalette.gold, fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Center(
              child: Container(
                width: 72,
                height: 72,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppPalette.night,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppPalette.border),
                ),
                child: Text(_ad.emoji, style: const TextStyle(fontSize: 36)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _ad.title,
              textAlign: TextAlign.center,
              style: AppTypography.title.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 6),
            Text(
              _ad.tagline,
              textAlign: TextAlign.center,
              style: AppTypography.label.copyWith(color: AppPalette.moveLight),
            ),
            const SizedBox(height: 12),
            Text(
              _ad.message,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 22),
            PressableButton(
              label: _canSkip ? 'Passer l\'annonce' : 'Patientez ($_secondsLeft s)',
              tone: _canSkip ? PressableTone.move : PressableTone.panel,
              onPressed: _canSkip ? () => Navigator.of(context).pop() : null,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _openPremiumModal,
              child: Text(
                '👑 Supprimer les pubs à vie (Pass Premium)',
                style: AppTypography.label.copyWith(color: AppPalette.gold, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
