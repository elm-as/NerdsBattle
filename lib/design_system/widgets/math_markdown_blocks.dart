import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../app_palette.dart';
import '../app_typography.dart';

/// Rendu KaTeX sécurisé avec repli monospace tabulaire en cas d'erreur de syntaxe.
class TeXFormulaView extends StatelessWidget {
  const TeXFormulaView({
    super.key,
    required this.tex,
    required this.color,
    required this.size,
    this.mathStyle = MathStyle.text,
  });

  final String tex;
  final Color color;
  final double size;
  final MathStyle mathStyle;

  @override
  Widget build(BuildContext context) {
    return Math.tex(
      tex,
      textStyle: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w600),
      mathStyle: mathStyle,
      onErrorFallback: (_) => Text(
        tex,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontFamily: AppTypography.numberFamily,
        ),
      ),
    );
  }
}

/// Formule mathématique inline mise à l'échelle si nécessaire.
class InlineMathSpanWidget extends StatelessWidget {
  const InlineMathSpanWidget({
    super.key,
    required this.tex,
    required this.color,
    required this.size,
    this.mathStyle = MathStyle.text,
  });

  final String tex;
  final Color color;
  final double size;
  final MathStyle mathStyle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: TeXFormulaView(
          tex: tex,
          color: color,
          size: size,
          mathStyle: mathStyle,
        ),
      ),
    );
  }
}

/// Bloc centré d'équation mathématique avec défilement horizontal.
class MarkdownBlockMathCard extends StatelessWidget {
  const MarkdownBlockMathCard({
    super.key,
    required this.tex,
    required this.color,
    required this.size,
  });

  final String tex;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppPalette.canvas,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppPalette.border),
      ),
      alignment: Alignment.center,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: TeXFormulaView(
          tex: tex,
          color: color,
          size: size * 1.08,
          mathStyle: MathStyle.display,
        ),
      ),
    );
  }
}

/// Citation encadrée avec barre latérale verte académique.
class MarkdownBlockquoteCard extends StatelessWidget {
  const MarkdownBlockquoteCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppPalette.successSurface.withValues(alpha: 0.6),
        borderRadius: const BorderRadius.horizontal(right: Radius.circular(10)),
        border: const Border(left: BorderSide(color: AppPalette.duoGreen, width: 3.5)),
      ),
      child: child,
    );
  }
}

/// Élément de liste à puce avec gestion d'indentation multi-niveaux.
class MarkdownBulletItem extends StatelessWidget {
  const MarkdownBulletItem({
    super.key,
    required this.child,
    this.indentLevel = 0,
  });

  final Widget child;
  final int indentLevel;

  @override
  Widget build(BuildContext context) {
    final safeLevel = indentLevel.clamp(0, 4);
    final isNested = safeLevel > 0;
    return Padding(
      padding: EdgeInsets.only(left: safeLevel * 14.0, bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 7),
            width: isNested ? 5 : 6,
            height: isNested ? 5 : 6,
            decoration: BoxDecoration(
              color: isNested ? AppPalette.inkMute : AppPalette.duoGreen,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Élément de liste numérotée avec chiffres tabulaires.
class MarkdownOrderedItem extends StatelessWidget {
  const MarkdownOrderedItem({
    super.key,
    required this.numLabel,
    required this.size,
    required this.child,
  });

  final String numLabel;
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 24),
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Text(
                '$numLabel.',
                style: AppTypography.number.copyWith(
                  color: AppPalette.duoGreenShadow,
                  fontSize: size,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Bloc de code ou diagramme replié en monospace avec en-tête de langage.
class MarkdownCodeBlock extends StatelessWidget {
  const MarkdownCodeBlock({
    super.key,
    required this.code,
    required this.language,
  });

  final String code;
  final String language;

  @override
  Widget build(BuildContext context) {
    final headerLabel =
        language == 'mermaid' ? 'SCHÉMA LOGIQUE' : language.toUpperCase();

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: AppPalette.panel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppPalette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (headerLabel.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: const BoxDecoration(
                color: AppPalette.panelHighlight,
                border: Border(bottom: BorderSide(color: AppPalette.border)),
              ),
              child: Text(
                headerLabel,
                style: AppTypography.label.copyWith(
                  fontSize: 10,
                  color: AppPalette.inkSoft,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Text(
                code,
                style: AppTypography.number.copyWith(
                  fontSize: 12.5,
                  color: AppPalette.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Conteneur de titre Markdown (`#` à `######`) avec accentuation bleue pour H1/H2.
class MarkdownHeadingContainer extends StatelessWidget {
  const MarkdownHeadingContainer({
    super.key,
    required this.level,
    required this.child,
  });

  final int level;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (level <= 2) {
      return Container(
        margin: const EdgeInsets.only(top: 14, bottom: 7),
        padding: const EdgeInsets.only(left: 10, top: 2, bottom: 4),
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: AppPalette.duoBlue, width: 3.5)),
        ),
        child: child,
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: child,
    );
  }
}
