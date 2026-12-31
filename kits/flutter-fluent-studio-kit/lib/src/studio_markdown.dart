import 'package:fluent_ui/fluent_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'studio_feedback.dart';
import 'studio_markdown_code_viewers.dart';
import 'studio_markdown_inline.dart';
import 'studio_markdown_math_view.dart';
import 'studio_markdown_parser.dart';
import 'studio_markdown_viewers.dart';
import 'studio_skin.dart';
import 'studio_surfaces.dart';

/// Renders inline font styling directly and collapses all structural Markdown blocks
/// into compact clickable chips that lazily parse and open in a centered modal dialog.
///
/// When [expandInline] is true (used inside `<details>` / callout modals), nested blocks
/// render directly inline instead of spawning nested modal dialogs.
class StudioMarkdown extends StatelessWidget {
  const StudioMarkdown({
    super.key,
    required this.text,
    this.reasoning,
    this.labels = const StudioMarkdownLabels(),
    this.extractTaskLists = false,
    this.expandInline = false,
    this.baseTextStyle,
    this.monoFontFamily,
    this.svgBuilder,
    this.onLinkTap,
    this.onOpenTaskList,
    this.onFillPrompt,
    this.onSaveFile,
  });

  final String text;
  final String? reasoning;
  final StudioMarkdownLabels labels;
  final bool extractTaskLists;
  final bool expandInline;
  final TextStyle? baseTextStyle;
  final String? monoFontFamily;
  final StudioMarkdownSvgBuilder? svgBuilder;
  final ValueChanged<String>? onLinkTap;
  final ValueChanged<StudioMarkdownTaskList>? onOpenTaskList;
  final ValueChanged<String>? onFillPrompt;
  final StudioMarkdownSaveFile? onSaveFile;

  void _openTaskList(BuildContext context, StudioMarkdownTaskList taskList) {
    if (onOpenTaskList != null) {
      onOpenTaskList!(taskList);
      return;
    }
    showStudioMarkdownTaskListModal(
      context,
      taskList: taskList,
      labels: labels,
      baseTextStyle: baseTextStyle,
      monoFontFamily: monoFontFamily,
      onLinkTap: onLinkTap,
      onFillPrompt: onFillPrompt,
    );
  }

  Widget _buildExpandedNestedMarkdown(BuildContext context, String nestedText) {
    return StudioMarkdown(
      text: nestedText,
      labels: labels,
      expandInline: true,
      baseTextStyle: baseTextStyle,
      monoFontFamily: monoFontFamily,
      svgBuilder: svgBuilder,
      onLinkTap: onLinkTap,
      onOpenTaskList: onOpenTaskList,
      onFillPrompt: onFillPrompt,
      onSaveFile: onSaveFile,
    );
  }

  void _openInlineImage(BuildContext context, StudioInlineSpan span, TextStyle baseStyle) {
    showStudioMarkdownBlockModal(
      context,
      block: StudioMarkdownBlock(
        kind: StudioMarkdownBlockKind.image,
        rawContent: span.url,
        nativeTitle: span.text.isNotEmpty ? span.text : null,
        imageUrl: span.url,
        imageAlt: span.alt,
      ),
      labels: labels,
      monoFontFamily: monoFontFamily,
      svgBuilder: svgBuilder,
      nestedMarkdownBuilder: _buildExpandedNestedMarkdown,
      onLinkTap: onLinkTap,
      onFillPrompt: onFillPrompt,
      onSaveFile: onSaveFile,
      baseTextStyle: baseStyle,
    );
  }

  void _openFootnote(BuildContext context, String id, String body) {
    showStudioMarkdownFootnoteModal(
      context,
      id: id,
      body: body,
      labels: labels,
      baseTextStyle: baseTextStyle,
      monoFontFamily: monoFontFamily,
      onLinkTap: onLinkTap,
      onFillPrompt: onFillPrompt,
    );
  }

  TextStyle _headingStyle(TextStyle base, int level) {
    final (size, weight) = switch (level) {
      1 => (17.5, FontWeight.w700),
      2 => (16.0, FontWeight.w700),
      3 => (14.5, FontWeight.w600),
      4 => (13.5, FontWeight.w600),
      _ => (13.0, FontWeight.w600),
    };
    return base.copyWith(fontSize: size, fontWeight: weight, height: 1.35);
  }

  Widget _buildExpandedBlock(BuildContext context, StudioMarkdownBlock block, StudioSkinPalette p, TextStyle baseStyle) {
    return switch (block.kind) {
      StudioMarkdownBlockKind.code => () {
          if (svgBuilder != null &&
              (block.codeKind == StudioCodeBlockKind.svg || block.codeKind == StudioCodeBlockKind.mermaid)) {
            final svg = block.codeKind == StudioCodeBlockKind.mermaid
                ? renderStudioMermaidToSvg(block.rawContent, isDark: p.isDark)
                : sanitizeStudioSvg(block.rawContent, currentColorHex: p.isDark ? '#F3F6FC' : '#1A1A1A');
            if (svg != null && svg.isNotEmpty) {
              return StudioWell(
                padding: const EdgeInsets.all(10),
                backgroundColor: p.wellSurface,
                borderColor: p.border,
                depth: 0.3,
                child: SizedBox(
                  width: double.infinity,
                  height: 220,
                  child: svgBuilder!(context, svg),
                ),
              );
            }
          }
          return StudioCodeModalView(
            rawContent: block.rawContent,
            language: block.language,
            monoFontFamily: monoFontFamily,
          );
        }(),
      StudioMarkdownBlockKind.orderedList || StudioMarkdownBlockKind.unorderedList => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in parseStudioMarkdownListItems(
              block.rawContent,
              ordered: block.kind == StudioMarkdownBlockKind.orderedList,
            ))
              Padding(
                padding: EdgeInsets.fromLTRB(item.depth * 16.0, 2, 0, 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 22,
                      child: Text(
                        block.kind == StudioMarkdownBlockKind.orderedList ? '${item.marker}.' : '•',
                        style: baseStyle.copyWith(fontWeight: FontWeight.w600, color: p.accent),
                      ),
                    ),
                    Expanded(
                      child: buildStudioInlineRichText(
                        context,
                        text: item.text,
                        baseStyle: baseStyle,
                        monoFontFamily: monoFontFamily,
                        imageFallbackLabel: labels.imageBlock,
                        onLinkTap: onLinkTap,
                        onImageTap: (span) => _openInlineImage(context, span, baseStyle),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      StudioMarkdownBlockKind.alert => StudioInfoBar(
          severity: switch (block.alertKind) {
            StudioAlertKind.tip => InfoBarSeverity.success,
            StudioAlertKind.warning => InfoBarSeverity.warning,
            StudioAlertKind.caution => InfoBarSeverity.error,
            StudioAlertKind.note || StudioAlertKind.important => InfoBarSeverity.info,
          },
          isLong: true,
          title: Text(block.nativeTitle?.isNotEmpty == true ? block.nativeTitle! : labels.alertTitle(block.alertKind)),
          content: block.rawContent.isNotEmpty
              ? _buildExpandedNestedMarkdown(context, block.rawContent)
              : null,
        ),
      StudioMarkdownBlockKind.quote => Container(
          decoration: BoxDecoration(
            color: p.wellSurface,
            borderRadius: BorderRadius.circular(6),
            border: Border(left: BorderSide(color: p.accent, width: 3)),
          ),
          padding: const EdgeInsets.all(10),
          child: _buildExpandedNestedMarkdown(context, block.rawContent),
        ),
      StudioMarkdownBlockKind.details => StudioWell(
          padding: const EdgeInsets.all(10),
          backgroundColor: p.wellSurface,
          borderColor: p.border,
          depth: 0.3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (block.nativeTitle?.isNotEmpty == true) ...[
                Text(block.nativeTitle!, style: baseStyle.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
              ],
              _buildExpandedNestedMarkdown(context, block.rawContent),
            ],
          ),
        ),
      StudioMarkdownBlockKind.thinking => StudioWell(
          padding: const EdgeInsets.all(10),
          backgroundColor: p.wellSurface,
          borderColor: p.border,
          depth: 0.25,
          child: buildStudioInlineRichText(
            context,
            text: block.rawContent,
            baseStyle: baseStyle.copyWith(color: p.inkSecondary),
            monoFontFamily: monoFontFamily,
            imageFallbackLabel: labels.imageBlock,
            onLinkTap: onLinkTap,
          ),
        ),
      StudioMarkdownBlockKind.math => StudioWell(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          backgroundColor: p.wellSurface,
          borderColor: p.border,
          depth: 0.3,
          child: Center(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: StudioMathFormulaView(
                latex: block.rawContent,
                fontSize: 16,
                color: p.ink,
              ),
            ),
          ),
        ),
      StudioMarkdownBlockKind.table => _buildInlineTable(context, block.rawContent, p, baseStyle),
      StudioMarkdownBlockKind.image => Align(
          alignment: Alignment.centerLeft,
          child: StudioMarkdownTriggerChip(
            label: resolveStudioMarkdownTriggerTitle(block, labels),
            icon: LucideIcons.image,
            accent: p.accent,
            onPressed: () => showStudioMarkdownBlockModal(
              context,
              block: block,
              labels: labels,
              monoFontFamily: monoFontFamily,
              svgBuilder: svgBuilder,
              nestedMarkdownBuilder: _buildExpandedNestedMarkdown,
              onLinkTap: onLinkTap,
              onFillPrompt: onFillPrompt,
              onSaveFile: onSaveFile,
              baseTextStyle: baseStyle,
            ),
          ),
        ),
      _ => buildStudioInlineRichText(
          context,
          text: block.rawContent,
          baseStyle: baseStyle,
          monoFontFamily: monoFontFamily,
          imageFallbackLabel: labels.imageBlock,
          onLinkTap: onLinkTap,
          onImageTap: (span) => _openInlineImage(context, span, baseStyle),
        ),
    };
  }

  Widget _buildInlineTable(BuildContext context, String raw, StudioSkinPalette p, TextStyle baseStyle) {
    final data = parseStudioMarkdownTable(raw);
    if (data.headers.isEmpty) return const SizedBox.shrink();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Table(
        defaultColumnWidth: const IntrinsicColumnWidth(),
        border: TableBorder.all(color: p.border.withValues(alpha: 0.7), width: 0.5),
        children: [
          TableRow(
            decoration: BoxDecoration(color: p.wellSurface),
            children: [
              for (final h in data.headers)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Text(stripStudioInlineMarkers(h), style: baseStyle.copyWith(fontWeight: FontWeight.w600, fontSize: 12.5)),
                ),
            ],
          ),
          for (final row in data.rows)
            TableRow(
              children: [
                for (final cell in row)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: buildStudioInlineRichText(
                      context,
                      text: cell,
                      baseStyle: baseStyle.copyWith(fontSize: 12.5),
                      monoFontFamily: monoFontFamily,
                      imageFallbackLabel: labels.imageBlock,
                      onLinkTap: onLinkTap,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final doc = parseStudioMarkdownDocument(text);
    final thinkingParts = <String>[
      if (reasoning != null && reasoning!.trim().isNotEmpty) reasoning!.trim(),
      for (final b in doc.blocks)
        if (b.kind == StudioMarkdownBlockKind.thinking && b.rawContent.trim().isNotEmpty)
          b.rawContent.trim(),
    ];
    final nonThinkingBlocks = [
      for (final b in doc.blocks)
        if (b.kind != StudioMarkdownBlockKind.thinking) b,
    ];
    final mergedThinking = thinkingParts.join('\n\n');
    final orderedBlocks = <StudioMarkdownBlock>[
      if (mergedThinking.isNotEmpty)
        StudioMarkdownBlock(
          kind: StudioMarkdownBlockKind.thinking,
          rawContent: mergedThinking,
        ),
      ...nonThinkingBlocks,
    ];
    if (orderedBlocks.isEmpty) return const SizedBox.shrink();

    final p = StudioSkinScope.of(context).palette;
    final baseStyle = baseTextStyle ?? TextStyle(fontSize: 13, color: p.ink, height: 1.5);
    final children = <Widget>[];
    final pendingChips = <Widget>[];

    void flushChips() {
      if (pendingChips.isEmpty) return;
      if (children.isNotEmpty) children.add(const SizedBox(height: 8));
      children.add(
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: List<Widget>.of(pendingChips),
        ),
      );
      pendingChips.clear();
    }

    for (final block in orderedBlocks) {
      if (block.kind == StudioMarkdownBlockKind.taskList) {
        if (extractTaskLists) continue;
        final list = block.taskList;
        if (list == null) continue;
        if (expandInline) {
          flushChips();
          if (children.isNotEmpty) children.add(const SizedBox(height: 8));
          for (final item in list.items) {
            children.add(
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Icon(
                      item.checked ? LucideIcons.circleCheck : LucideIcons.circle,
                      size: 14,
                      color: item.checked ? p.positive : p.muted,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: buildStudioInlineRichText(
                        context,
                        text: item.text,
                        baseStyle: item.checked
                            ? baseStyle.copyWith(color: p.muted, decoration: TextDecoration.lineThrough)
                            : baseStyle,
                        monoFontFamily: monoFontFamily,
                        onLinkTap: onLinkTap,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          continue;
        }
        final label = list.title.trim().isNotEmpty ? list.title.trim() : '${labels.taskListBlock} ${list.doneCount}/${list.totalCount}';
        pendingChips.add(
          StudioMarkdownTriggerChip(
            label: label,
            icon: LucideIcons.listChecks,
            accent: list.doneCount == list.totalCount && list.totalCount > 0 ? p.positive : p.accent,
            onPressed: () => _openTaskList(context, list),
          ),
        );
        continue;
      }

      if (block.isCollapsible) {
        if (expandInline) {
          flushChips();
          if (children.isNotEmpty) children.add(const SizedBox(height: 8));
          children.add(_buildExpandedBlock(context, block, p, baseStyle));
          continue;
        }
        final (icon, accent) = resolveStudioMarkdownBlockVisual(block, p);
        final label = resolveStudioMarkdownTriggerTitle(block, labels);
        pendingChips.add(
          StudioMarkdownTriggerChip(
            label: label,
            icon: icon,
            accent: accent,
            onPressed: () => showStudioMarkdownBlockModal(
              context,
              block: block,
              labels: labels,
              monoFontFamily: monoFontFamily,
              svgBuilder: svgBuilder,
              nestedMarkdownBuilder: _buildExpandedNestedMarkdown,
              onLinkTap: onLinkTap,
              onFillPrompt: onFillPrompt,
              onSaveFile: onSaveFile,
              baseTextStyle: baseStyle,
            ),
          ),
        );
        continue;
      }

      flushChips();
      if (children.isNotEmpty) children.add(const SizedBox(height: 8));

      switch (block.kind) {
        case StudioMarkdownBlockKind.heading:
          children.add(
            buildStudioInlineRichText(
              context,
              text: block.rawContent,
              baseStyle: _headingStyle(baseStyle, block.headingLevel),
              monoFontFamily: monoFontFamily,
              imageFallbackLabel: labels.imageBlock,
              footnotes: doc.footnotes,
              onLinkTap: onLinkTap,
              onImageTap: (span) => _openInlineImage(context, span, baseStyle),
              onFootnoteTap: (id, body) => _openFootnote(context, id, body),
            ),
          );
          if (block.headingLevel <= 2) {
            children.add(const SizedBox(height: 4));
            children.add(const StudioDivider());
          }
        case StudioMarkdownBlockKind.divider:
          children.add(const StudioDivider());
        case StudioMarkdownBlockKind.paragraph:
        default:
          children.add(
            buildStudioInlineRichText(
              context,
              text: block.rawContent,
              baseStyle: baseStyle,
              monoFontFamily: monoFontFamily,
              imageFallbackLabel: labels.imageBlock,
              footnotes: doc.footnotes,
              onLinkTap: onLinkTap,
              onImageTap: (span) => _openInlineImage(context, span, baseStyle),
              onFootnoteTap: (id, body) => _openFootnote(context, id, body),
            ),
          );
      }
    }
    flushChips();

    if (children.isEmpty && doc.taskLists.isNotEmpty) {
      final list = doc.taskLists.last;
      final label = list.title.trim().isNotEmpty ? list.title.trim() : '${labels.taskListBlock} ${list.doneCount}/${list.totalCount}';
      children.add(
        Align(
          alignment: Alignment.centerLeft,
          child: StudioMarkdownTriggerChip(
            label: label,
            icon: LucideIcons.listChecks,
            accent: list.doneCount == list.totalCount && list.totalCount > 0 ? p.positive : p.accent,
            onPressed: () => _openTaskList(context, list),
          ),
        ),
      );
    }

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
    return expandInline ? content : SelectionArea(child: content);
  }
}
