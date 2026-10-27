import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../design_system/app_palette.dart';
import '../design_system/app_typography.dart';

/// Barre de navigation tactile et chunky inspirée de Duolingo.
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: const BoxDecoration(
          color: AppPalette.panel,
          border: Border(
            top: BorderSide(color: AppPalette.border, width: 2),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildTabItem(
                index: 0,
                currentIndex: currentIndex,
                label: 'SENTIER',
                icon: Icons.map_rounded,
                activeColor: AppPalette.duoGreen,
              ),
              _buildTabItem(
                index: 1,
                currentIndex: currentIndex,
                label: 'ARÈNE',
                icon: Icons.sports_esports_rounded,
                activeColor: AppPalette.duoBlue,
              ),
              _buildTabItem(
                index: 2,
                currentIndex: currentIndex,
                label: 'COURS',
                icon: Icons.menu_book_rounded,
                activeColor: AppPalette.duoYellow,
              ),
              _buildTabItem(
                index: 3,
                currentIndex: currentIndex,
                label: 'LIGUES',
                icon: Icons.emoji_events_rounded,
                activeColor: AppPalette.duoOrange,
              ),
              _buildTabItem(
                index: 4,
                currentIndex: currentIndex,
                label: 'PROFIL',
                icon: Icons.person_rounded,
                activeColor: AppPalette.duoPurple,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabItem({
    required int index,
    required int currentIndex,
    required String label,
    required IconData icon,
    required Color activeColor,
  }) {
    final isSelected = index == currentIndex;

    return Expanded(
      child: GestureDetector(
        onTap: () => _onTap(index),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? activeColor.withValues(alpha: 0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? activeColor.withValues(alpha: 0.6) : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: isSelected ? activeColor : AppPalette.inkMute,
                size: 24,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: AppTypography.label.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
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
