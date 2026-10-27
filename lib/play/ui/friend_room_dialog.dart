import 'dart:math';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';

/// Modal permettant de créer ou rejoindre un salon privé entre camarades.
class FriendRoomDialog extends StatefulWidget {
  const FriendRoomDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => const FriendRoomDialog(),
    );
  }

  @override
  State<FriendRoomDialog> createState() => _FriendRoomDialogState();
}

class _FriendRoomDialogState extends State<FriendRoomDialog> {
  late final TextEditingController _joinController;
  late final String _generatedCode;
  bool _isJoining = false;

  @override
  void initState() {
    super.initState();
    _joinController = TextEditingController();
    _generatedCode = 'NB-${1000 + Random().nextInt(9000)}';
  }

  @override
  void dispose() {
    _joinController.dispose();
    super.dispose();
  }

  void _startHostRoom() {
    Navigator.of(context).pop();
    context.push('/battle?mode=friend&room=$_generatedCode');
  }

  void _joinFriendRoom() {
    final code = _joinController.text.trim().toUpperCase();
    if (code.isEmpty) return;

    Navigator.of(context).pop();
    context.push('/battle?mode=friend&room=$code');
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
                const Text('DÉFI DIRECT D\'AMI', style: AppTypography.label),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: AppPalette.inkSoft, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (!_isJoining) _buildHostSection() else _buildJoinSection(),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => setState(() => _isJoining = !_isJoining),
              child: Text(
                _isJoining ? 'Créer plutôt mon propre salon' : 'J\'ai déjà un code d\'ami',
                style: AppTypography.body.copyWith(color: AppPalette.moveLight, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHostSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Partage ce code avec ton camarade de classe :',
          style: AppTypography.body,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: AppPalette.night,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppPalette.border),
          ),
          child: Center(
            child: Text(
              _generatedCode,
              style: AppTypography.number.copyWith(
                fontSize: 28,
                color: AppPalette.gold,
                letterSpacing: 3,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        PressableButton(
          label: 'Lancer le salon',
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
          onPressed: _joinFriendRoom,
        ),
      ],
    );
  }
}
