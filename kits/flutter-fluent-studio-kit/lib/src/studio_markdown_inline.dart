import 'package:fluent_ui/fluent_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'studio_markdown_parser.dart';
import 'studio_skin.dart';

/// Callback triggered when an inline image chip is tapped.
typedef StudioMarkdownImageTap = void Function(StudioInlineSpan imageSpan);

/// Callback triggered when a clickable footnote reference superscript is tapped.
typedef StudioMarkdownFootnoteTap = void Function(String id, String body);

String _formatFootnoteTooltip(String body) {
  final cleaned = stripStudioInlineMarkers(body).replaceAll(RegExp(r'\s+'), ' ').trim();
  if (cleaned.length <= 120) return cleaned;
  return '${cleaned.substring(0, 120)}…';
}

/// Compact clickable hyperlink-style semantic chip representing a collapsed Markdown block.
class StudioMarkdownTriggerChip extends StatelessWidget {
  const StudioMarkdownTriggerChip({
    super.key,
    required this.label,
    required this.icon,
    required this.accent,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    return HoverButton(
      onPressed: onPressed,
      builder: (_, states) {
        final hovered = states.contains(WidgetState.hovered);
        final pressed = states.contains(WidgetState.pressed);
        final bgAlpha = p.isDark
            ? (pressed ? 0.28 : (hovered ? 0.22 : 0.14))
            : (pressed ? 0.18 : (hovered ? 0.13 : 0.08));
        return Semantics(
          button: true,
          label: label,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: bgAlpha),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: accent.withValues(alpha: hovered ? 0.7 : 0.35),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 13, color: accent),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: accent,
                      decoration: hovered ? TextDecoration.underline : null,
                      decorationColor: accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Builds inline rich text supporting bold, italic, strikethrough, inline code, `<kbd>`, links, and inline image chips.
Widget buildStudioInlineRichText(
  BuildContext context, {
  required String text,
  required TextStyle baseStyle,
  String? monoFontFamily,
  String imageFallbackLabel = '图片',
  Map<String, String> footnotes = const {},
  ValueChanged<String>? onLinkTap,
  StudioMarkdownImageTap? onImageTap,
  StudioMarkdownFootnoteTap? onFootnoteTap,
}) {
  final p = StudioSkinScope.of(context).palette;
  final spans = parseStudioInlineSpans(text);
  if (spans.isEmpty) return const SizedBox.shrink();

  final baseFontSize = baseStyle.fontSize ?? 13.0;
  final supFontSize = (baseFontSize * 0.68).clamp(8.5, 11.0);
  final supElevation = baseFontSize * 0.40;
  final boldStyle = baseStyle.copyWith(fontWeight: FontWeight.w600);
  final italicStyle = baseStyle.copyWith(fontStyle: FontStyle.italic);
  final boldItalicStyle = baseStyle.copyWith(fontWeight: FontWeight.w600, fontStyle: FontStyle.italic);
  final strikeStyle = baseStyle.copyWith(decoration: TextDecoration.lineThrough, color: p.muted);
  final inlineCodeStyle = baseStyle.copyWith(
    fontFamily: monoFontFamily,
    fontSize: baseFontSize - 0.5,
    fontWeight: FontWeight.w500,
    backgroundColor: p.wellSurface,
  );

  return Text.rich(
    TextSpan(
      style: baseStyle,
      children: [
        for (final span in spans)
          switch (span.kind) {
            StudioInlineSpanKind.plain => TextSpan(text: span.text),
            StudioInlineSpanKind.bold => TextSpan(text: span.text, style: boldStyle),
            StudioInlineSpanKind.italic => TextSpan(text: span.text, style: italicStyle),
            StudioInlineSpanKind.boldItalic => TextSpan(text: span.text, style: boldItalicStyle),
            StudioInlineSpanKind.strikethrough => TextSpan(text: span.text, style: strikeStyle),
            StudioInlineSpanKind.code => TextSpan(text: span.text, style: inlineCodeStyle),
            StudioInlineSpanKind.kbd => WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: p.border),
                  ),
                  child: Text(
                    span.text,
                    style: TextStyle(
                      fontSize: (baseStyle.fontSize ?? 13) - 1.5,
                      fontWeight: FontWeight.w600,
                      color: p.ink,
                      fontFamily: monoFontFamily,
                    ),
                  ),
                ),
              ),
            StudioInlineSpanKind.link => WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: HoverButton(
                  onPressed: onLinkTap != null ? () => onLinkTap(span.url) : null,
                  builder: (_, states) => Text(
                    span.text,
                    style: baseStyle.copyWith(
                      color: p.accent,
                      decoration: TextDecoration.underline,
                      decorationColor: p.accent.withValues(alpha: states.contains(WidgetState.hovered) ? 1.0 : 0.55),
                    ),
                  ),
                ),
              ),
            StudioInlineSpanKind.image => WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: StudioMarkdownTriggerChip(
                  label: span.text.isNotEmpty ? span.text : imageFallbackLabel,
                  icon: LucideIcons.image,
                  accent: p.accent,
                  onPressed: () => onImageTap?.call(span),
                ),
              ),
            StudioInlineSpanKind.math => WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: p.wellSurface,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    formatStudioLatexToUnicode(span.text),
                    style: baseStyle.copyWith(
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w500,
                      color: p.ink,
                    ),
                  ),
                ),
              ),
            StudioInlineSpanKind.footnoteRef => footnotes.containsKey(span.text)
                ? WidgetSpan(
                    alignment: PlaceholderAlignment.aboveBaseline,
                    baseline: TextBaseline.alphabetic,
                    child: Padding(
                      padding: EdgeInsets.only(left: 1, right: 1, bottom: supElevation),
                      child: () {
                        final tooltipText = _formatFootnoteTooltip(footnotes[span.text]!);
                        final button = HoverButton(
                          onPressed: () => onFootnoteTap?.call(span.text, footnotes[span.text]!),
                          builder: (_, states) {
                            final hovered = states.contains(WidgetState.hovered);
                            final pressed = states.contains(WidgetState.pressed);
                            return Semantics(
                              button: true,
                              label: '[${span.text}]',
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0.5),
                                decoration: BoxDecoration(
                                  color: pressed
                                      ? p.accent.withValues(alpha: 0.22)
                                      : (hovered ? p.accent.withValues(alpha: 0.14) : null),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Text(
                                  '[${span.text}]',
                                  style: TextStyle(
                                    fontSize: supFontSize,
                                    fontWeight: FontWeight.w700,
                                    color: p.accent,
                                    height: 1.0,
                                    decoration: hovered ? TextDecoration.underline : null,
                                    decorationColor: p.accent,
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                        return tooltipText.isNotEmpty
                            ? Tooltip(
                                message: tooltipText,
                                child: button,
                              )
                            : button;
                      }(),
                    ),
                  )
                : TextSpan(text: '[^${span.text}]'),
          },
      ],
    ),
  );
}
