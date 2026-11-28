import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/responsive_content_frame.dart';
import '../../monetization/ui/kid_ad_dialog.dart';
import '../logic/battle_providers.dart';
import '../logic/battle_state.dart';
import 'battle_combo_banner.dart';
import 'battle_finished_view.dart';
import 'battle_option_card.dart';
import 'battle_progress_bar.dart';
import 'battle_question_card.dart';
import 'battle_result_drawer.dart';

class BattleScreen extends ConsumerStatefulWidget {
  const BattleScreen({
    super.key,
    this.mode = BattleMode.ranked,
    this.roomCode,
    this.stepIndex,
    this.subject,
    this.courseSlug,
  });

  final BattleMode mode;
  final String? roomCode;
  final int? stepIndex;
  final String? subject;
  final String? courseSlug;

  @override
  ConsumerState<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends ConsumerState<BattleScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(battleNotifierProvider.notifier).startMatchmaking(
            mode: widget.mode,
            roomCode: widget.roomCode,
            subject: widget.subject,
            courseSlug: widget.courseSlug,
            stepIndex: widget.stepIndex,
          );
    });
  }

  void _handleQuitConfirm() {
    final warningText = switch (widget.mode) {
      BattleMode.ranked => 'Tout abandon en duel classé compte comme un forfait.',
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
      if (previous?.status != BattleStatus.finished &&
          next.status == BattleStatus.finished &&
          next.shouldShowInterstitialAd) {
        Future.delayed(const Duration(milliseconds: 900), () {
          if (!context.mounted) return;
          KidAdDialog.show(context);
        });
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
          child: _buildStageView(state),
        ),
      ),
    );
  }

  Widget _buildStageView(BattleState state) {
    if (state.status == BattleStatus.matching) {
      return _buildMatchingView(state);
    }
    if (state.waitingForOpponentSync) {
      return _buildSyncingView(state);
    }
    if (state.status == BattleStatus.finished) {
      return BattleFinishedView(
        state: state,
        onPlayAgain: () => ref.read(battleNotifierProvider.notifier).startMatchmaking(
              mode: widget.mode,
              roomCode: widget.roomCode,
              subject: widget.subject,
              courseSlug: widget.courseSlug,
              stepIndex: widget.stepIndex,
            ),
      );
    }
    return _buildActiveBattleView(state);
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

  Widget _buildSyncingView(BattleState state) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppPalette.duoGreen, strokeWidth: 3.5),
            const SizedBox(height: 20),
            const Text('Dernière vérification...', style: AppTypography.title),
            const SizedBox(height: 6),
            Text(
              'Attente des dernières réponses de ${state.opponentName}.',
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(color: AppPalette.inkSoft),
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
    final correctText = question.options.isNotEmpty
        ? question.options[question.correctIndex.clamp(0, question.options.length - 1)]
        : '';

    return ResponsiveContentFrame(
      child: Column(
      children: [
        BattleProgressBar(
          currentIndex: state.currentIndex,
          totalQuestions: state.questions.length,
          secondsLeft: state.secondsLeft,
          onClose: _handleQuitConfirm,
        ),
        BattleDuelHeader(state: state),
        BattleComboBanner(streak: state.currentStreak),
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
                BattleQuestionCard(question: question),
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
            currentStreak: state.currentStreak,
            onContinue: () => ref.read(battleNotifierProvider.notifier).advanceNextQuestionImmediately(),
          ),
      ],
      ),
    );
  }
}
