import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../design_system/app_palette.dart';
import '../design_system/app_typography.dart';

/// Barre de navigation inférieure claire et tactile inspirée de Duolingo et Nomad.
class MainScaffold extends StatelessWidget {
  const MainScaffold({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onTap(int index) {
    if (index == navigationShell.currentIndex) return;
    HapticFeedback.lightImpact();
    navigationShell.goBranch(index, initialLocation: true);
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = navigationShell.currentIndex;

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: const BoxDecoration(
          color: AppPalette.panelRaised,
          border: Border(
            top: BorderSide(color: AppPalette.border, width: 2),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              _NavTabItem(
                label: 'Arène',
                icon: Icons.bolt_rounded,
                activeColor: AppPalette.duoGreen,
                isSelected: currentIndex == 0,
                onTap: () => _onTap(0),
              ),
              const SizedBox(width: 6),
              _NavTabItem(
                label: 'Cours',
                icon: Icons.menu_book_rounded,
                activeColor: AppPalette.duoBlue,
                isSelected: currentIndex == 1,
                onTap: () => _onTap(1),
              ),
              const SizedBox(width: 6),
              _NavTabItem(
                label: 'Ligue',
                icon: Icons.emoji_events_rounded,
                activeColor: AppPalette.duoYellow,
                isSelected: currentIndex == 2,
                onTap: () => _onTap(2),
              ),
              const SizedBox(width: 6),
              _NavTabItem(
                label: 'Profil',
                icon: Icons.person_rounded,
                activeColor: AppPalette.duoPurple,
                isSelected: currentIndex == 3,
                onTap: () => _onTap(3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.label,
    required this.icon,
    required this.activeColor,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color activeColor;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: isSelected
                ? activeColor.withValues(alpha: 0.13)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? activeColor.withValues(alpha: 0.75)
                  : Colors.transparent,
              width: 1.8,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: activeColor.withValues(alpha: 0.35),
                      offset: const Offset(0, 2.5),
                      blurRadius: 0,
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: isSelected ? activeColor : AppPalette.inkMute,
                size: 24,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                  color: isSelected ? activeColor : AppPalette.inkMute,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
