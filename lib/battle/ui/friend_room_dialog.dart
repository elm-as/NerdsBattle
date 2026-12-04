import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_dialog_shell.dart';
import '../../design_system/widgets/pressable_button.dart';

/// Modal permettant de créer ou rejoindre un salon privé entre camarades.
class FriendRoomDialog extends StatefulWidget {
  const FriendRoomDialog({
    super.key,
    this.subjectId,
    this.initialRoomCode,
    this.friendName,
  });

  final String? subjectId;
  final String? initialRoomCode;
  final String? friendName;

  static Future<void> show(
    BuildContext context, {
    String? subjectId,
    String? initialRoomCode,
    String? friendName,
  }) {
    return showAppDialog<void>(
      context,
      builder: (_) => FriendRoomDialog(
        subjectId: subjectId,
        initialRoomCode: initialRoomCode,
        friendName: friendName,
      ),
    );
  }

  @override
  State<FriendRoomDialog> createState() => _FriendRoomDialogState();
}

class _FriendRoomDialogState extends State<FriendRoomDialog> {
  late final TextEditingController _joinController;
  late final String _generatedCode;
  bool _isJoining = false;
  bool _copied = false;

  @override
  void initState() {
    super.initState();
    _joinController = TextEditingController();
    _generatedCode =
        widget.initialRoomCode ?? 'NB-${1000 + Random().nextInt(9000)}';
  }

  @override
  void dispose() {
    _joinController.dispose();
    super.dispose();
  }

  String _buildBattleRoute(String code) {
    final subjectQuery =
        (widget.subjectId != null && widget.subjectId!.isNotEmpty)
            ? '&subject=${widget.subjectId}'
            : '';
    return '/battle?mode=friend&room=$code$subjectQuery';
  }

  void _copyRoomCode() {
    Clipboard.setData(ClipboardData(text: _generatedCode));
    HapticFeedback.selectionClick();
    setState(() => _copied = true);
  }

  void _startHostRoom() {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(_buildBattleRoute(_generatedCode));
  }

  void _joinFriendRoom() {
    final code = _joinController.text.trim().toUpperCase();
    if (code.isEmpty) return;

    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(_buildBattleRoute(code));
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.friendName != null
        ? 'Défie ${widget.friendName}'
        : 'Salon privé';

    return AppDialogShell(
      eyebrow: 'Duel entre amis',
      icon: Icons.people_alt_rounded,
      accent: AppPalette.duoBlue,
      children: [
        AppDialogHeadline(title: title),
        const SizedBox(height: 16),
        _buildModeToggle(),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: !_isJoining
              ? KeyedSubtree(key: const ValueKey('host'), child: _buildHostSection())
              : KeyedSubtree(key: const ValueKey('join'), child: _buildJoinSection()),
        ),
      ],
    );
  }

  Widget _buildModeToggle() {
    Widget segment(String label, bool selected, VoidCallback onTap) {
      return Expanded(
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: selected ? AppPalette.panelRaised : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              boxShadow: selected
                  ? const [BoxShadow(color: AppPalette.borderShadow, blurRadius: 4, offset: Offset(0, 1))]
                  : null,
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: AppTypography.label.copyWith(
                color: selected ? AppPalette.ink : AppPalette.inkMute,
                fontSize: 12,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppPalette.panel,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          segment('Créer un salon', !_isJoining, () => setState(() => _isJoining = false)),
          segment("J'ai un code", _isJoining, () => setState(() => _isJoining = true)),
        ],
      ),
    );
  }

  Widget _buildHostSection() {
    final subtitle = widget.friendName != null
        ? 'Envoie ce code à ${widget.friendName} pour qu\'il te rejoigne :'
        : 'Partage ce code avec ton camarade de classe :';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(subtitle, style: AppTypography.body),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: _copyRoomCode,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: BoxDecoration(
              color: AppPalette.warningSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppPalette.duoYellow.withValues(alpha: 0.5), width: 1.5),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _generatedCode,
                    style: AppTypography.number.copyWith(
                      fontSize: 26,
                      color: AppPalette.duoYellowShadow,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    _copied ? Icons.check_rounded : Icons.copy_rounded,
                    size: 18,
                    color: AppPalette.duoYellowShadow,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_copied) ...[
          const SizedBox(height: 6),
          Text(
            'Code copié dans le presse-papiers !',
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(
              color: AppPalette.duoGreen,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const SizedBox(height: 20),
        PressableButton(
          label: 'Ouvrir le salon d\'attente',
          tone: PressableTone.gold,
          onPressed: _startHostRoom,
        ),
      ],
    );
  }

  Widget _buildJoinSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Saisis le code partagé par ton ami :',
          style: AppTypography.body,
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _joinController,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          style: AppTypography.title.copyWith(letterSpacing: 2),
          decoration: const InputDecoration(
            hintText: 'Ex: NB-4821',
            prefixIcon: Icon(Icons.tag, color: AppPalette.inkSoft),
          ),
        ),
        const SizedBox(height: 20),
        PressableButton(
          label: 'Rejoindre le duel',
          tone: PressableTone.blue,
          onPressed: _joinFriendRoom,
        ),
      ],
    );
  }
}
