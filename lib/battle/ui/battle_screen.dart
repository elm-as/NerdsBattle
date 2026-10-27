import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/board_pattern.dart';
import '../../design_system/widgets/kid_ad_dialog.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../monetization/logic/monetization_providers.dart';
import '../../retention/logic/retention_providers.dart';
import '../logic/battle_providers.dart';
import '../logic/battle_state.dart';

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
        child: Stack(
          children: [
            const Positioned.fill(child: BoardPattern(color: Color(0x06F0D9B5))),
            if (state.status == BattleStatus.matching)
              _buildMatchingView(state)
            else if (state.status == BattleStatus.finished)
              _buildFinishedView(state)
            else
              _buildActiveBattleView(state),
          ],
        ),
      ),
    );
  }

  Widget _buildMatchingView(BattleState state) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox.square(
            dimension: 48,
            child: CircularProgressIndicator(color: AppPalette.move, strokeWidth: 3),
          ),
          const SizedBox(height: 24),
          Text(state.opponentName, style: AppTypography.title),
          const SizedBox(height: 8),
          const Text('Recherche d\'un élève de ton niveau...', style: AppTypography.body),
        ],
      ),
    );
  }

  Widget _buildActiveBattleView(BattleState state) {
    final question = state.currentQuestion;
    if (question == null) return const SizedBox.shrink();

    return Column(
      children: [
        _buildScoreBar(state),
        const SizedBox(height: 16),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildQuestionCard(question, state),
                const Spacer(),
                ...List.generate(
                  question.options.length,
                  (index) => _buildOptionTile(question, index, state),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildScoreBar(BattleState state) {
    final modeLabel = state.mode == BattleMode.solo
        ? 'ENTRAÎNEMENT'
        : (state.isRealtime ? 'EN DIRECT' : 'DUEL CLASSÉ');
    final modeColor = state.mode == BattleMode.solo
        ? AppPalette.move
        : (state.isRealtime ? AppPalette.moveLight : AppPalette.gold);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: AppPalette.panel,
        border: Border(bottom: BorderSide(color: AppPalette.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildScoreColumn('TOI (${state.playerElo})', state.playerScore, AppPalette.move),
          Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: modeColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  modeLabel,
                  style: AppTypography.label.copyWith(color: modeColor, fontSize: 10),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: AppPalette.night,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppPalette.border),
                ),
                child: Text(
                  '${state.secondsLeft}s',
                  style: AppTypography.number.copyWith(color: AppPalette.gold),
                ),
              ),
            ],
          ),
          _buildScoreColumn('${state.opponentName} (${state.opponentElo})', state.opponentScore, AppPalette.loss),
        ],
      ),
    );
  }

  Widget _buildScoreColumn(String name, int score, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(name, style: AppTypography.label, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 2),
        Text('$score', style: AppTypography.number.copyWith(fontSize: 26, color: color)),
      ],
    );
  }

  Widget _buildQuestionCard(dynamic question, BattleState state) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('QUESTION ${state.currentIndex + 1}/${state.questions.length}',
                  style: AppTypography.label.copyWith(color: AppPalette.move)),
              const Spacer(),
              Text(question.subject.toUpperCase(), style: AppTypography.label),
            ],
          ),
          const SizedBox(height: 14),
          Text(question.prompt, style: AppTypography.title.copyWith(fontSize: 17, height: 1.35)),
        ],
      ),
    );
  }

  Widget _buildOptionTile(dynamic question, int index, BattleState state) {
    final optionText = question.options[index];
    final isSelected = state.selectedAnswer == index;
    final isAnswered = state.isCurrentAnswered;
    final isCorrect = question.correctIndex == index;

    Color background = AppPalette.panel;
    Color border = AppPalette.border;
    Color text = AppPalette.ink;

    if (isAnswered) {
      if (isCorrect) {
        background = AppPalette.moveDeep.withValues(alpha: 0.35);
        border = AppPalette.move;
        text = AppPalette.moveLight;
      } else if (isSelected) {
        background = AppPalette.loss.withValues(alpha: 0.35);
        border = AppPalette.loss;
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: isAnswered ? null : () => ref.read(battleNotifierProvider.notifier).answerQuestion(index),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border, width: isSelected || (isAnswered && isCorrect) ? 1.8 : 1),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppPalette.night,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  String.fromCharCode(65 + index),
                  style: AppTypography.label.copyWith(color: AppPalette.ink),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(child: Text(optionText, style: AppTypography.body.copyWith(color: text))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFinishedView(BattleState state) {
    final outcome = state.outcome;
    final title = outcome == BattleOutcome.victory ? 'VICTOIRE !' : (outcome == BattleOutcome.defeat ? 'DÉFAITE' : 'ÉGALITÉ');
    final titleColor = outcome == BattleOutcome.victory ? AppPalette.moveLight : (outcome == BattleOutcome.defeat ? AppPalette.loss : AppPalette.gold);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: AppTypography.display.copyWith(color: titleColor, fontSize: 36)),
            const SizedBox(height: 12),
            Text('${state.playerScore} - ${state.opponentScore} contre ${state.opponentName}', style: AppTypography.body),
            const SizedBox(height: 8),
            Text(
              state.matchInsight,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(
                color: AppPalette.inkSoft,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppPalette.panel,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppPalette.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStat(
                    state.mode == BattleMode.solo ? 'ELO' : 'ELO • ${state.playerTier.label.toUpperCase()}',
                    state.mode == BattleMode.solo ? '0' : '${state.eloDelta >= 0 ? '+' : ''}${state.eloDelta}',
                    AppPalette.gold,
                  ),
                  _buildStat('XP', '+${state.xpGained}', AppPalette.moveLight),
                ],
              ),
            ),
            const SizedBox(height: 32),
            PressableButton(
              label: widget.mode == BattleMode.solo ? 'Nouvelle session solo' : 'Rejouer un duel',
              onPressed: () => ref.read(battleNotifierProvider.notifier).startMatchmaking(
                    mode: widget.mode,
                    roomCode: widget.roomCode,
                  ),
            ),
            const SizedBox(height: 12),
            PressableButton(
              label: 'Retour à l\'accueil',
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
        Text(value, style: AppTypography.number.copyWith(fontSize: 28, color: color)),
        const SizedBox(height: 4),
        Text(label, style: AppTypography.label),
      ],
    );
  }
}
