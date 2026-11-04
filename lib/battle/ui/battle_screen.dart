import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/kid_ad_dialog.dart';
import '../../design_system/widgets/math_formatted_text.dart';
import '../../leaderboard/logic/leaderboard_providers.dart';
import '../../monetization/logic/monetization_providers.dart';
import '../../profile/logic/profile_providers.dart';
import '../../retention/logic/retention_providers.dart';
import '../logic/battle_providers.dart';
import '../logic/battle_state.dart';
import 'battle_finished_view.dart';
import 'battle_option_card.dart';
import 'battle_progress_bar.dart';
import 'battle_result_drawer.dart';

class BattleScreen extends ConsumerStatefulWidget {
  const BattleScreen({
    super.key,
    this.mode = BattleMode.ranked,
    this.roomCode,
    this.stepIndex,
    this.subject,
  });

  final BattleMode mode;
  final String? roomCode;
  final int? stepIndex;
  final String? subject;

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
            subject: widget.subject,
          );
    });
  }

  void _handleQuitConfirm() {
    final warningText = switch (widget.mode) {
      BattleMode.ranked => 'Tout abandon en duel classé interrompt la manche en cours.',
      BattleMode.solo => 'Ton entraînement en cours sera interrompu (sans perte d\'Elo).',
      BattleMode.friend => 'Tu vas quitter ce salon privé de duel entre amis.',
    };
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppPalette.panelRaised,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Quitter la partie ?', style: AppTypography.title),
        content: Text(warningText, style: AppTypography.body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('RESTER', style: AppTypography.label.copyWith(color: AppPalette.duoGreen)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(battleNotifierProvider.notifier).abortBattle();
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
        ref.invalidate(currentProfileProvider);
        ref.invalidate(leaderboardProvider);
        if (next.outcome == BattleOutcome.victory && widget.stepIndex != null) {
          ref.read(retentionNotifierProvider.notifier).advanceStep(widget.stepIndex!);
        }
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

    return PopScope(
      canPop: state.status == BattleStatus.finished,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleQuitConfirm();
      },
      child: Scaffold(
        backgroundColor: AppPalette.canvas,
        body: SafeArea(
          child: switch (state.status) {
            BattleStatus.matching => _buildMatchingView(state),
            BattleStatus.finished => BattleFinishedView(
                state: state,
                onPlayAgain: () => ref.read(battleNotifierProvider.notifier).startMatchmaking(
                      mode: widget.mode,
                      roomCode: widget.roomCode,
                      subject: widget.subject,
                    ),
              ),
            _ => _buildActiveBattleView(state),
          },
        ),
      ),
    );
  }

  Widget _buildMatchingView(BattleState state) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppPalette.duoBlue.withValues(alpha: 0.12),
                border: Border.all(color: AppPalette.duoBlue, width: 2.5),
              ),
              alignment: Alignment.center,
              child: const CircularProgressIndicator(color: AppPalette.duoBlue, strokeWidth: 3.5),
            ),
            const SizedBox(height: 28),
            Text(
              state.opponentName,
              textAlign: TextAlign.center,
              style: AppTypography.title.copyWith(fontSize: 20),
            ),
            const SizedBox(height: 8),
            const Text(
              'Recherche d\'un adversaire de ton niveau...',
              textAlign: TextAlign.center,
              style: AppTypography.body,
            ),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () {
                ref.read(battleNotifierProvider.notifier).abortBattle();
                context.go('/');
              },
              child: Text(
                'Annuler et retourner à l\'accueil',
                style: AppTypography.label.copyWith(color: AppPalette.inkSoft),
              ),
            ),
          ],
        ),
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
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: ListView(
              key: ValueKey(state.currentIndex),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              physics: const BouncingScrollPhysics(),
              children: [
                _buildSpeechQuestionCard(question),
                const SizedBox(height: 18),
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
              ],
            ),
          ),
        ),
        if (isAnswered)
          BattleResultDrawer(
            isCorrect: isCorrect,
            correctAnswerText: correctText,
            explanation: question.explanation,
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
        children: [
          Expanded(
            child: Row(
              children: [
                const Icon(Icons.person_rounded, size: 18, color: AppPalette.duoGreen),
                const SizedBox(width: 4),
                Text('TOI', style: AppTypography.label.copyWith(color: AppPalette.duoGreen)),
                const SizedBox(width: 8),
                Text('${state.playerScore}', style: AppTypography.number.copyWith(fontSize: 18, color: AppPalette.duoGreen)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text('VS', style: AppTypography.label.copyWith(fontSize: 10, color: AppPalette.inkMute)),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('${state.opponentScore}', style: AppTypography.number.copyWith(fontSize: 18, color: AppPalette.duoRed)),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    state.opponentName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label.copyWith(color: AppPalette.duoRed),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  state.isRealtime ? Icons.person_outline_rounded : Icons.smart_toy_rounded,
                  size: 16,
                  color: AppPalette.duoRed,
                ),
              ],
            ),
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
        boxShadow: const [BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppPalette.duoBlue.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  question.subject.toString().toUpperCase(),
                  style: AppTypography.label.copyWith(color: AppPalette.duoBlue, fontSize: 10),
                ),
              ),
              const Spacer(),
              const Icon(Icons.school_rounded, size: 14, color: AppPalette.duoGreen),
              const SizedBox(width: 4),
              Text('Question Officielle', style: AppTypography.label.copyWith(fontSize: 11, color: AppPalette.inkSoft)),
            ],
          ),
          const SizedBox(height: 12),
          MathFormattedText(
            text: question.prompt as String,
            textStyle: AppTypography.title.copyWith(fontSize: 17, height: 1.35),
            fontSize: 17,
          ),
        ],
      ),
    );
  }
}
