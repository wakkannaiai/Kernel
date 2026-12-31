import 'package:fluent_ui/fluent_ui.dart';
import 'studio_markdown_math_parser.dart';
import 'studio_skin.dart';

/// Offline 2D Flutter math renderer supporting stacked fractions, radicals with vinculum bar,
/// scripts, stacked big-operator limits, stretchy delimiters, accents, and matrices/cases.
class StudioMathFormulaView extends StatelessWidget {
  const StudioMathFormulaView({
    super.key,
    required this.latex,
    this.fontSize = 18,
    this.color,
    this.displayStyle = true,
  });

  final String latex;
  final double fontSize;
  final Color? color;
  final bool displayStyle;

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    final fg = color ?? p.ink;
    final ast = parseStudioLatexMath(latex);
    final semantic = formatStudioLatexToUnicode(latex);

    return Semantics(
      label: semantic,
      child: _buildNode(ast, fontSize, fg, displayStyle: displayStyle),
    );
  }

  Widget _buildNode(
    StudioMathNode node,
    double size,
    Color fg, {
    required bool displayStyle,
  }) {
    return switch (node) {
      StudioMathText() => _buildTextRun([node], size, fg),
      StudioMathSpace(:final em) => SizedBox(width: em > 0 ? size * em : 0),
      StudioMathRow(:final children) => _buildRow(children, size, fg, displayStyle: displayStyle),
      StudioMathFrac() => _buildFraction(node, size, fg),
      StudioMathSqrt() => _buildSqrt(node, size, fg, displayStyle: displayStyle),
      StudioMathScripts() => _buildScripts(node, size, fg, displayStyle: displayStyle),
      StudioMathDelimiter() => _buildDelimiter(node, size, fg, displayStyle: displayStyle),
      StudioMathAccent() => _buildAccent(node, size, fg, displayStyle: displayStyle),
      StudioMathMatrix() => _buildMatrix(node, size, fg, displayStyle: displayStyle),
    };
  }

  Widget _buildRow(
    List<StudioMathNode> children,
    double size,
    Color fg, {
    required bool displayStyle,
  }) {
    if (children.isEmpty) return const SizedBox.shrink();
    final widgets = <Widget>[];
    var pendingText = <StudioMathText>[];

    void flushText() {
      if (pendingText.isEmpty) return;
      widgets.add(_buildTextRun(pendingText, size, fg));
      pendingText = <StudioMathText>[];
    }

    for (var i = 0; i < children.length; i++) {
      final child = children[i];
      if (child is StudioMathText && !child.isBigOp) {
        pendingText.add(child);
        continue;
      }
      flushText();
      if (i > 0 && _isBigOpNode(children[i - 1]) && child is! StudioMathSpace) {
        widgets.add(SizedBox(width: size * 0.22));
      }
      widgets.add(_buildNode(child, size, fg, displayStyle: displayStyle));
    }
    flushText();
    if (widgets.length == 1) return widgets.first;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: widgets,
    );
  }

  bool _isBigOpNode(StudioMathNode node) {
    if (node is StudioMathText) return node.isBigOp;
    if (node is StudioMathScripts && node.base is StudioMathText) {
      return (node.base as StudioMathText).isBigOp;
    }
    return false;
  }

  Widget _buildTextRun(List<StudioMathText> tokens, double size, Color fg) {
    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontSize: size,
          color: fg,
          height: 1.15,
        ),
        children: [
          for (final tok in tokens)
            TextSpan(
              text: tok.isOperator ? ' ${tok.text} ' : tok.text,
              style: TextStyle(
                fontSize: tok.isBigOp ? size * (tok.text.length == 1 ? 1.45 : 1.0) : size,
                fontStyle: tok.italic ? FontStyle.italic : FontStyle.normal,
                fontWeight: tok.bold ? FontWeight.w700 : FontWeight.w400,
                color: fg,
                height: tok.isBigOp ? 1.0 : 1.15,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFraction(StudioMathFrac node, double size, Color fg) {
    final childSize = (size * 0.86).clamp(11.0, size);
    final barThickness = (size * 0.072).clamp(1.1, 1.8);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: size * 0.16),
      child: IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(size * 0.14, 0, size * 0.14, size * 0.14),
              child: Center(
                child: _buildNode(node.numerator, childSize, fg, displayStyle: false),
              ),
            ),
            if (node.showBar)
              Container(height: barThickness, color: fg)
            else
              SizedBox(height: size * 0.2),
            Padding(
              padding: EdgeInsets.fromLTRB(size * 0.14, size * 0.14, size * 0.14, 0),
              child: Center(
                child: _buildNode(node.denominator, childSize, fg, displayStyle: false),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSqrt(
    StudioMathSqrt node,
    double size,
    Color fg, {
    required bool displayStyle,
  }) {
    final stroke = (size * 0.072).clamp(1.1, 1.8);
    final leftGap = size * 0.62;
    final topGap = size * 0.18;
    final radical = CustomPaint(
      painter: _RadicalPainter(
        color: fg,
        strokeWidth: stroke,
        leftGap: leftGap,
        topGap: topGap,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(leftGap + size * 0.08, topGap + stroke, size * 0.12, size * 0.05),
        child: _buildNode(node.radicand, size, fg, displayStyle: displayStyle),
      ),
    );

    if (node.index == null) return radical;
    final indexSize = (size * 0.56).clamp(9.0, 12.0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: EdgeInsets.only(left: indexSize * 0.55),
          child: radical,
        ),
        Positioned(
          left: 0,
          top: 0,
          child: _buildNode(node.index!, indexSize, fg, displayStyle: false),
        ),
      ],
    );
  }

  Widget _buildScripts(
    StudioMathScripts node,
    double size,
    Color fg, {
    required bool displayStyle,
  }) {
    final scriptSize = (size * 0.66).clamp(9.5, size * 0.72);
    final isBigOp = node.base is StudioMathText && (node.base as StudioMathText).isBigOp;

    if (displayStyle && isBigOp) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: size * 0.08),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (node.sup != null)
              Padding(
                padding: EdgeInsets.only(bottom: size * 0.06),
                child: _buildNode(node.sup!, scriptSize, fg, displayStyle: false),
              ),
            _buildNode(node.base, size, fg, displayStyle: true),
            if (node.sub != null)
              Padding(
                padding: EdgeInsets.only(top: size * 0.06),
                child: _buildNode(node.sub!, scriptSize, fg, displayStyle: false),
              ),
          ],
        ),
      );
    }

    final supWidget = node.sup != null
        ? _buildNode(node.sup!, scriptSize, fg, displayStyle: false)
        : null;
    final subWidget = node.sub != null
        ? _buildNode(node.sub!, scriptSize, fg, displayStyle: false)
        : null;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildNode(node.base, size, fg, displayStyle: displayStyle),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            supWidget ?? SizedBox(height: size * 0.44),
            SizedBox(height: size * 0.04),
            subWidget ?? SizedBox(height: size * 0.44),
          ],
        ),
      ],
    );
  }

  Widget _buildDelimiter(
    StudioMathDelimiter node,
    double size,
    Color fg, {
    required bool displayStyle,
  }) {
    final leftPad = node.left.isEmpty ? 0.0 : size * 0.48;
    final rightPad = node.right.isEmpty ? 0.0 : size * 0.48;
    final stroke = (size * 0.072).clamp(1.1, 1.8);
    return CustomPaint(
      painter: _DelimiterPainter(
        left: node.left,
        right: node.right,
        color: fg,
        strokeWidth: stroke,
        leftWidth: leftPad,
        rightWidth: rightPad,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(leftPad, size * 0.06, rightPad, size * 0.06),
        child: _buildNode(node.body, size, fg, displayStyle: displayStyle),
      ),
    );
  }

  Widget _buildAccent(
    StudioMathAccent node,
    double size,
    Color fg, {
    required bool displayStyle,
  }) {
    final stroke = (size * 0.068).clamp(1.0, 1.6);
    final body = _buildNode(node.body, size, fg, displayStyle: displayStyle);
    if (node.kind == 'overline') {
      return IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(height: stroke, color: fg),
            SizedBox(height: size * 0.06),
            Center(child: body),
          ],
        ),
      );
    }
    if (node.kind == 'underline') {
      return IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: body),
            SizedBox(height: size * 0.06),
            Container(height: stroke, color: fg),
          ],
        ),
      );
    }
    final mark = switch (node.kind) {
      'hat' => '^',
      'vec' => '→',
      'tilde' => '~',
      'dot' => '·',
      'ddot' => '··',
      _ => '',
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          mark,
          style: TextStyle(fontSize: (size * 0.65).clamp(9.0, 13.0), color: fg, height: 0.72),
        ),
        body,
      ],
    );
  }

  Widget _buildMatrix(
    StudioMathMatrix node,
    double size,
    Color fg, {
    required bool displayStyle,
  }) {
    if (node.rows.isEmpty) return const SizedBox.shrink();
    if (node.rows.length == 1 && node.rows.first.length == 1 && node.left.isEmpty && node.right.isEmpty) {
      return _buildNode(node.rows.first.first, size, fg, displayStyle: displayStyle);
    }
    final maxCols = node.rows.fold<int>(1, (acc, row) => row.length > acc ? row.length : acc);
    final table = Table(
      defaultColumnWidth: const IntrinsicColumnWidth(),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        for (final row in node.rows)
          TableRow(
            children: [
              for (var c = 0; c < maxCols; c++)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: size * 0.28, vertical: size * 0.16),
                  child: Align(
                    alignment: node.alignPairs
                        ? (c.isEven ? Alignment.centerRight : Alignment.centerLeft)
                        : Alignment.center,
                    child: c < row.length
                        ? _buildNode(row[c], size, fg, displayStyle: displayStyle)
                        : const SizedBox.shrink(),
                  ),
                ),
            ],
          ),
      ],
    );
    if (node.left.isEmpty && node.right.isEmpty) return table;
    final leftPad = node.left.isEmpty ? 0.0 : size * 0.56;
    final rightPad = node.right.isEmpty ? 0.0 : size * 0.56;
    final stroke = (size * 0.072).clamp(1.1, 1.8);
    return CustomPaint(
      painter: _DelimiterPainter(
        left: node.left,
        right: node.right,
        color: fg,
        strokeWidth: stroke,
        leftWidth: leftPad,
        rightWidth: rightPad,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(leftPad, size * 0.08, rightPad, size * 0.08),
        child: table,
      ),
    );
  }
}

class _RadicalPainter extends CustomPainter {
  const _RadicalPainter({
    required this.color,
    required this.strokeWidth,
    required this.leftGap,
    required this.topGap,
  });

  final Color color;
  final double strokeWidth;
  final double leftGap;
  final double topGap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final barY = topGap * 0.45;
    final bottomY = size.height - strokeWidth;
    final hookStartY = size.height * 0.62;

    final path = Path()
      ..moveTo(strokeWidth * 0.5, hookStartY)
      ..lineTo(leftGap * 0.24, hookStartY - size.height * 0.08)
      ..lineTo(leftGap * 0.48, bottomY)
      ..lineTo(leftGap * 0.94, barY)
      ..lineTo(size.width, barY);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _RadicalPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.leftGap != leftGap ||
      oldDelegate.topGap != topGap;
}

class _DelimiterPainter extends CustomPainter {
  const _DelimiterPainter({
    required this.left,
    required this.right,
    required this.color,
    required this.strokeWidth,
    required this.leftWidth,
    required this.rightWidth,
  });

  final String left;
  final String right;
  final Color color;
  final double strokeWidth;
  final double leftWidth;
  final double rightWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (left.isNotEmpty) _drawDelim(canvas, paint, left, 0, leftWidth, size.height, isLeft: true);
    if (right.isNotEmpty) {
      _drawDelim(canvas, paint, right, size.width - rightWidth, rightWidth, size.height, isLeft: false);
    }
  }

  void _drawDelim(
    Canvas canvas,
    Paint paint,
    String symbol,
    double x0,
    double w,
    double h, {
    required bool isLeft,
  }) {
    final padY = strokeWidth * 1.1;
    final top = padY;
    final bot = h - padY;
    final midY = h * 0.5;
    final cx = x0 + w * 0.5;
    final inset = w * 0.24;
    final path = Path();

    switch (symbol) {
      case '(':
      case ')':
        final outerX = isLeft ? x0 + w - inset : x0 + inset;
        final ctrlX = isLeft ? x0 + inset * 0.5 : x0 + w - inset * 0.5;
        path
          ..moveTo(outerX, top)
          ..quadraticBezierTo(ctrlX, midY, outerX, bot);
      case '[':
      case ']':
        final edgeX = isLeft ? x0 + inset : x0 + w - inset;
        final lipX = isLeft ? x0 + w - inset * 0.6 : x0 + inset * 0.6;
        path
          ..moveTo(lipX, top)
          ..lineTo(edgeX, top)
          ..lineTo(edgeX, bot)
          ..lineTo(lipX, bot);
      case '{':
      case '}':
        final tipX = isLeft ? x0 + inset * 0.35 : x0 + w - inset * 0.35;
        final stemX = isLeft ? x0 + w * 0.52 : x0 + w * 0.48;
        final endX = isLeft ? x0 + w - inset * 0.45 : x0 + inset * 0.45;
        path
          ..moveTo(endX, top)
          ..quadraticBezierTo(stemX, top, stemX, top + (midY - top) * 0.35)
          ..lineTo(stemX, midY - (midY - top) * 0.22)
          ..quadraticBezierTo(stemX, midY, tipX, midY)
          ..quadraticBezierTo(stemX, midY, stemX, midY + (bot - midY) * 0.22)
          ..lineTo(stemX, bot - (bot - midY) * 0.35)
          ..quadraticBezierTo(stemX, bot, endX, bot);
      case '|':
        path
          ..moveTo(cx, top)
          ..lineTo(cx, bot);
      case '‖':
        final sep = w * 0.16;
        path
          ..moveTo(cx - sep, top)
          ..lineTo(cx - sep, bot)
          ..moveTo(cx + sep, top)
          ..lineTo(cx + sep, bot);
      case '⟨':
      case '⟩':
        final outerX = isLeft ? x0 + w - inset : x0 + inset;
        final tipX = isLeft ? x0 + inset * 0.6 : x0 + w - inset * 0.6;
        path
          ..moveTo(outerX, top)
          ..lineTo(tipX, midY)
          ..lineTo(outerX, bot);
      case '⌊':
      case '⌋':
        final edgeX = isLeft ? x0 + inset : x0 + w - inset;
        final lipX = isLeft ? x0 + w - inset * 0.6 : x0 + inset * 0.6;
        path
          ..moveTo(edgeX, top)
          ..lineTo(edgeX, bot)
          ..lineTo(lipX, bot);
      case '⌈':
      case '⌉':
        final edgeX = isLeft ? x0 + inset : x0 + w - inset;
        final lipX = isLeft ? x0 + w - inset * 0.6 : x0 + inset * 0.6;
        path
          ..moveTo(lipX, top)
          ..lineTo(edgeX, top)
          ..lineTo(edgeX, bot);
      default:
        return;
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _DelimiterPainter oldDelegate) =>
      oldDelegate.left != left ||
      oldDelegate.right != right ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.leftWidth != leftWidth ||
      oldDelegate.rightWidth != rightWidth;
}
