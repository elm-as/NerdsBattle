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
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
        decoration: const BoxDecoration(
          color: AppPalette.panelRaised,
          border: Border(
            top: BorderSide(color: AppPalette.border, width: 1.0),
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
              _NavTabItem(
                label: 'Cours',
                icon: Icons.menu_book_rounded,
                activeColor: AppPalette.duoBlue,
                isSelected: currentIndex == 1,
                onTap: () => _onTap(1),
              ),
              _NavTabItem(
                label: 'Ligue',
                icon: Icons.emoji_events_rounded,
                activeColor: AppPalette.duoYellow,
                isSelected: currentIndex == 2,
                onTap: () => _onTap(2),
              ),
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
    final fg = isSelected ? activeColor : AppPalette.inkMute;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: isSelected
                      ? activeColor.withValues(alpha: 0.12)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: fg, size: 22),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  letterSpacing: 0.1,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
