import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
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
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black54,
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
    final friendLabel = widget.friendName != null
        ? 'DÉFI CONTRE ${widget.friendName!.toUpperCase()}'
        : 'DÉFI DIRECT D\'AMI';

    return Dialog(
      backgroundColor: AppPalette.panelRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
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
                const Icon(
                  Icons.people_alt_rounded,
                  color: AppPalette.duoBlue,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    friendLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label.copyWith(
                      color: AppPalette.duoBlue,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.close,
                    color: AppPalette.inkSoft,
                    size: 20,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (!_isJoining) _buildHostSection() else _buildJoinSection(),
            const SizedBox(height: 14),
            TextButton(
              onPressed: () => setState(() => _isJoining = !_isJoining),
              child: Text(
                _isJoining
                    ? 'Créer plutôt mon propre salon'
                    : 'J\'ai déjà un code d\'ami',
                style: AppTypography.body.copyWith(
                  color: AppPalette.duoBlue,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        ),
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
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppPalette.duoYellow, width: 1.5),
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
