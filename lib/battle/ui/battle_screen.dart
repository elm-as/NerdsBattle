import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/kid_ad_dialog.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../monetization/logic/monetization_providers.dart';
import '../../retention/logic/retention_providers.dart';
import '../logic/battle_providers.dart';
import '../logic/battle_state.dart';
import 'battle_option_card.dart';
import 'battle_progress_bar.dart';
import 'battle_result_drawer.dart';

class BattleScreen extends ConsumerStatefulWidget {
  const BattleScreen({
    super.key,
    this.mode = BattleMode.ranked,
    this.roomCode,
  });

  final BattleMode mode;
  final String? roomCode;

  @override
  ConsumerState<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends ConsumerState<BattleScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(battleNotifierProvider.notifier).startMatchmaking(
            mode: widget.mode,
            roomCode: widget.roomCode,
          );
    });
  }

  void _handleQuitConfirm() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppPalette.panelRaised,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Quitter le duel ?', style: AppTypography.title),
        content: const Text(
          'Tout abandon en duel classé entraîne une perte d\'Elo.',
          style: AppTypography.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('RESTER', style: AppTypography.label.copyWith(color: AppPalette.duoGreen)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.go('/');
            },
            child: Text('ABANDONNER', style: AppTypography.label.copyWith(color: AppPalette.duoRed)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<BattleState>(battleNotifierProvider, (previous, next) {
      if (previous?.status != BattleStatus.finished && next.status == BattleStatus.finished) {
        ref.read(retentionNotifierProvider.notifier).recordDuel();
        final shouldShowAd = ref.read(monetizationNotifierProvider.notifier).onDuelCompleted();
        if (shouldShowAd) {
          Future.delayed(const Duration(milliseconds: 900), () {
            if (!context.mounted) return;
            KidAdDialog.show(context);
          });
        }
      }
    });

    final state = ref.watch(battleNotifierProvider);

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: switch (state.status) {
          BattleStatus.matching => _buildMatchingView(state),
          BattleStatus.finished => _buildFinishedView(state),
          _ => _buildActiveBattleView(state),
        },
      ),
    );
  }

  Widget _buildMatchingView(BattleState state) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppPalette.duoBlue.withValues(alpha: 0.15),
              border: Border.all(color: AppPalette.duoBlue, width: 2.5),
            ),
            alignment: Alignment.center,
            child: const CircularProgressIndicator(color: AppPalette.duoBlue, strokeWidth: 3.5),
          ),
          const SizedBox(height: 28),
          Text(state.opponentName, style: AppTypography.title.copyWith(fontSize: 20)),
          const SizedBox(height: 8),
          const Text('Recherche d\'un adversaire de ton niveau...', style: AppTypography.body),
        ],
      ),
    );
  }

  Widget _buildActiveBattleView(BattleState state) {
    final question = state.currentQuestion;
    if (question == null) return const SizedBox.shrink();

    final isAnswered = state.isCurrentAnswered;
    final isCorrect = isAnswered && state.selectedAnswer == question.correctIndex;
    final correctText = question.options[question.correctIndex];

    return Column(
      children: [
        BattleProgressBar(
          currentIndex: state.currentIndex,
          totalQuestions: state.questions.length,
          secondsLeft: state.secondsLeft,
          onClose: _handleQuitConfirm,
        ),
        _buildDuelHeader(state),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                _buildSpeechQuestionCard(question),
                const Spacer(),
                ...List.generate(
                  question.options.length,
                  (index) => BattleOptionCard(
                    index: index,
                    text: question.options[index],
                    isSelected: state.selectedAnswer == index,
                    isAnswered: isAnswered,
                    isCorrect: question.correctIndex == index,
                    onTap: () => ref.read(battleNotifierProvider.notifier).answerQuestion(index),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
        if (isAnswered)
          BattleResultDrawer(
            isCorrect: isCorrect,
            correctAnswerText: correctText,
            onContinue: () => ref.read(battleNotifierProvider.notifier).advanceNextQuestionImmediately(),
          ),
      ],
    );
  }

  Widget _buildDuelHeader(BattleState state) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Text('🧑‍🎓 ', style: TextStyle(fontSize: 16)),
              Text('TOI', style: AppTypography.label.copyWith(color: AppPalette.duoGreen)),
              const SizedBox(width: 8),
              Text('${state.playerScore}', style: AppTypography.number.copyWith(fontSize: 18, color: AppPalette.duoGreen)),
            ],
          ),
          Text('VS', style: AppTypography.label.copyWith(fontSize: 10, color: AppPalette.inkMute)),
          Row(
            children: [
              Text('${state.opponentScore}', style: AppTypography.number.copyWith(fontSize: 18, color: AppPalette.duoRed)),
              const SizedBox(width: 8),
              Text(state.opponentName, style: AppTypography.label.copyWith(color: AppPalette.duoRed)),
              const SizedBox(width: 4),
              const Text('🤖', style: TextStyle(fontSize: 14)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSpeechQuestionCard(dynamic question) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.border, width: 2),
        boxShadow: const [
          BoxShadow(
            color: AppPalette.borderShadow,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppPalette.duoBlue.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  question.subject.toString().toUpperCase(),
                  style: AppTypography.label.copyWith(color: AppPalette.duoBlue, fontSize: 10),
                ),
              ),
              const Spacer(),
              const Text('🦉 NerdOwi', style: TextStyle(fontSize: 12, color: AppPalette.inkSoft)),
            ],
          ),
          const SizedBox(height: 12),
          Text(question.prompt as String, style: AppTypography.title.copyWith(fontSize: 17, height: 1.35)),
        ],
      ),
    );
  }

  Widget _buildFinishedView(BattleState state) {
    final outcome = state.outcome;
    final isVictory = outcome == BattleOutcome.victory;
    final title = isVictory ? 'VICTOIRE !' : (outcome == BattleOutcome.defeat ? 'DÉFAITE' : 'ÉGALITÉ');
    final titleColor = isVictory ? AppPalette.duoGreen : (outcome == BattleOutcome.defeat ? AppPalette.duoRed : AppPalette.duoYellow);
    final iconEmoji = isVictory ? '🏆' : (outcome == BattleOutcome.defeat ? '💪' : '🤝');

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(iconEmoji, style: const TextStyle(fontSize: 56)),
            const SizedBox(height: 12),
            Text(title, style: AppTypography.display.copyWith(color: titleColor, fontSize: 34)),
            const SizedBox(height: 8),
            Text('${state.playerScore} - ${state.opponentScore} contre ${state.opponentName}', style: AppTypography.body),
            const SizedBox(height: 14),
            Text(
              state.matchInsight,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(color: AppPalette.inkSoft, fontSize: 13),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppPalette.panelRaised,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppPalette.border, width: 2),
                boxShadow: const [BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 3))],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStat(
                    state.mode == BattleMode.solo ? 'ELO' : 'ELO • ${state.playerTier.label.toUpperCase()}',
                    state.mode == BattleMode.solo ? '0' : '${state.eloDelta >= 0 ? '+' : ''}${state.eloDelta}',
                    AppPalette.duoYellow,
                  ),
                  _buildStat('XP GAGNÉS', '+${state.xpGained}', AppPalette.duoGreen),
                ],
              ),
            ),
            const SizedBox(height: 28),
            PressableButton(
              label: widget.mode == BattleMode.solo ? 'Nouvelle session' : 'Rejouer un duel',
              tone: PressableTone.green,
              onPressed: () => ref.read(battleNotifierProvider.notifier).startMatchmaking(
                    mode: widget.mode,
                    roomCode: widget.roomCode,
                  ),
            ),
            const SizedBox(height: 12),
            PressableButton(
              label: 'Retour au sentier',
              tone: PressableTone.panel,
              onPressed: () => context.go('/'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: AppTypography.number.copyWith(fontSize: 26, color: color)),
        const SizedBox(height: 4),
        Text(label, style: AppTypography.label.copyWith(fontSize: 10)),
      ],
    );
  }
}
