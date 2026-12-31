import 'package:flutter/widgets.dart';

/// Safe-area-aware anime/gacha lobby and HUD layout shell anchored around a
/// full-bleed Rule-of-Thirds [stage] with peripheral rails and a bottom-right
/// Gutenberg terminal / mobile natural thumb-zone [primaryCta] slot.
class GameHudSafeStage extends StatelessWidget {
  const GameHudSafeStage({
    super.key,
    required this.stage,
    this.topBar,
    this.leftRail,
    this.rightRail,
    this.bottomLeftOverlay,
    this.primaryCta,
    this.safeAreaPadding = const EdgeInsets.all(16),
    this.respectSystemSafeArea = true,
    this.compactRailBreakpoint = 600.0,
    this.hideSideRailsOnCompact = false,
  });

  final Widget stage;
  final Widget? topBar;
  final Widget? leftRail;
  final Widget? rightRail;
  final Widget? bottomLeftOverlay;
  final Widget? primaryCta;
  final EdgeInsets safeAreaPadding;
  final bool respectSystemSafeArea;
  final double compactRailBreakpoint;
  final bool hideSideRailsOnCompact;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isCompact = constraints.maxWidth < compactRailBreakpoint;
        final EdgeInsets effectivePadding =
            isCompact ? const EdgeInsets.all(10) : safeAreaPadding;
        final bool showRails = !(isCompact && hideSideRailsOnCompact);

        Widget overlay = Padding(
          padding: effectivePadding,
          child: Stack(
            children: [
              if (topBar != null)
                Align(
                  alignment: Alignment.topCenter,
                  child: topBar!,
                ),
              if (showRails && leftRail != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: leftRail!,
                ),
              if (showRails && rightRail != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: rightRail!,
                ),
              if (bottomLeftOverlay != null)
                Align(
                  alignment: Alignment.bottomLeft,
                  child: bottomLeftOverlay!,
                ),
              if (primaryCta != null)
                Align(
                  alignment: Alignment.bottomRight,
                  child: primaryCta!,
                ),
            ],
          ),
        );

        if (respectSystemSafeArea) {
          overlay = SafeArea(child: overlay);
        }

        return Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(child: stage),
            Positioned.fill(child: overlay),
          ],
        );
      },
    );
  }
}
