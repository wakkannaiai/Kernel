import 'package:flutter/widgets.dart';
import 'package:flutter_svg_kit/flutter_svg_kit.dart';

const List<String> _kDoodleIconIds = [
  'compass',
  'receipt',
  'wallet',
  'bell',
  'mail',
  'message',
  'calendar',
  'clock',
  'globe',
  'sparkles_ai',
  'edit_pen',
  'layers',
];

final List<SvgIconSpec> _kDoodleIcons = _kDoodleIconIds
    .map(
      (id) => kAppSvgIcons.firstWhere(
        (icon) => icon.id == id,
        orElse: () => kAppSvgIcons.first,
      ),
    )
    .toList();

/// Sparse pure-vector SVG doodle wallpaper overlay built from `flutter_svg_kit`
/// outline icons.
class SvgDoodleOverlay extends StatelessWidget {
  const SvgDoodleOverlay({
    super.key,
    required this.isDark,
    required this.tileScale,
    required this.strength,
  });

  final bool isDark;
  final double tileScale;
  final double strength;

  @override
  Widget build(BuildContext context) {
    final Color inkColor =
        isDark ? const Color(0xFFFFFFFF) : const Color(0xFF141821);
    final double iconOpacity = (strength * 2.8).clamp(0.06, 0.42);
    final double cellSize = (102.0 * tileScale).clamp(52.0, 180.0);
    final double iconSize = (24.0 * tileScale).clamp(16.0, 36.0);

    return ClipRect(
      child: Opacity(
        opacity: iconOpacity,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final int cols =
                ((constraints.maxWidth / cellSize).ceil() + 1).clamp(1, 18);
            final int rows =
                ((constraints.maxHeight / cellSize).ceil() + 1).clamp(1, 10);
            final List<Widget> children = [];
            for (int row = 0; row < rows; row++) {
              final double rowShift = row.isOdd ? cellSize * 0.5 : 0.0;
              for (int col = 0; col < cols; col++) {
                final int hash = (row * 7 + col * 13) % _kDoodleIcons.length;
                final double tilt = (((row * 5 + col * 11) % 5) - 2) * 0.14;
                final double dx = col * cellSize - rowShift + cellSize * 0.25;
                final double dy = row * cellSize + cellSize * 0.2;
                children.add(
                  Positioned(
                    left: dx,
                    top: dy,
                    child: Transform.rotate(
                      angle: tilt,
                      child: KernelSvgIcon(
                        spec: _kDoodleIcons[hash],
                        size: iconSize,
                        primaryColor: inkColor,
                        accentColor: inkColor,
                        duotone: false,
                      ),
                    ),
                  ),
                );
              }
            }
            return Stack(children: children);
          },
        ),
      ),
    );
  }
}
