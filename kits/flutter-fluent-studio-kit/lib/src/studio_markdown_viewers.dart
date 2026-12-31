import 'package:fluent_ui/fluent_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'studio_buttons.dart';
import 'studio_containers.dart';
import 'studio_feedback.dart';
import 'studio_markdown_code_viewers.dart';
import 'studio_markdown_inline.dart';
import 'studio_markdown_parser.dart';
import 'studio_skin.dart';
import 'studio_surfaces.dart';
import 'studio_toggles.dart';

export 'studio_markdown_code_viewers.dart'
    show
        StudioMarkdownContentBuilder,
        StudioMarkdownLabels,
        StudioMarkdownSaveFile,
        StudioMarkdownSvgBuilder;

/// Resolves the compact clickable chip label for a collapsed [StudioMarkdownBlock].
///
/// Priority: explicit `<title=...>` -> native syntax title -> alert/quote snippet -> element kind.
String resolveStudioMarkdownTriggerTitle(
  StudioMarkdownBlock block,
  StudioMarkdownLabels labels,
) {
  final explicit = block.explicitTitle?.trim() ?? '';
  if (explicit.isNotEmpty) return explicit;
  final native = block.nativeTitle?.trim() ?? '';
  if (native.isNotEmpty) return native;
  if (block.kind == StudioMarkdownBlockKind.alert || block.kind == StudioMarkdownBlockKind.quote) {
    final snippet = block.previewSnippet.trim();
    if (snippet.isNotEmpty) return snippet;
  }
  return switch (block.kind) {
    StudioMarkdownBlockKind.code => switch (block.codeKind) {
        StudioCodeBlockKind.diff => labels.diffBlock,
        StudioCodeBlockKind.command => labels.commandBlock,
        StudioCodeBlockKind.config => labels.configBlock,
        StudioCodeBlockKind.tree => labels.treeBlock,
        StudioCodeBlockKind.svg => labels.svgBlock,
        StudioCodeBlockKind.mermaid => labels.mermaidBlock,
        StudioCodeBlockKind.code => block.language.trim().isNotEmpty
            ? labels.typedCodeBlock(formatStudioCodeLanguageLabel(block.language))
            : labels.codeBlock,
      },
    StudioMarkdownBlockKind.table => labels.tableBlock,
    StudioMarkdownBlockKind.orderedList => labels.orderedListBlock,
    StudioMarkdownBlockKind.unorderedList => labels.unorderedListBlock,
    StudioMarkdownBlockKind.taskList => labels.taskListBlock,
    StudioMarkdownBlockKind.alert => labels.alertTitle(block.alertKind),
    StudioMarkdownBlockKind.quote => labels.quoteBlock,
    StudioMarkdownBlockKind.details => labels.detailsBlock,
    StudioMarkdownBlockKind.image => labels.imageBlock,
    StudioMarkdownBlockKind.thinking => labels.thinkingBlock,
    StudioMarkdownBlockKind.math => labels.mathBlock,
    StudioMarkdownBlockKind.heading ||
    StudioMarkdownBlockKind.paragraph ||
    StudioMarkdownBlockKind.divider =>
      '',
  };
}

/// Returns the semantic icon and accent tint representing a collapsed Markdown block.
(IconData icon, Color accent) resolveStudioMarkdownBlockVisual(
  StudioMarkdownBlock block,
  StudioSkinPalette p,
) {
  return switch (block.kind) {
    StudioMarkdownBlockKind.code => switch (block.codeKind) {
        StudioCodeBlockKind.diff => (LucideIcons.gitCompare, p.accent),
        StudioCodeBlockKind.command => (
            block.isHighRiskCommand ? LucideIcons.triangleAlert : LucideIcons.terminal,
            block.isHighRiskCommand ? p.warning : p.accent,
          ),
        StudioCodeBlockKind.config => (LucideIcons.settings2, p.accent),
        StudioCodeBlockKind.tree => (LucideIcons.gitFork, p.accent),
        StudioCodeBlockKind.svg => (LucideIcons.shapes, p.accent),
        StudioCodeBlockKind.mermaid => (LucideIcons.gitBranch, p.accent),
        StudioCodeBlockKind.code => (LucideIcons.code, p.accent),
      },
    StudioMarkdownBlockKind.table => (LucideIcons.table, p.accent),
    StudioMarkdownBlockKind.orderedList => (LucideIcons.listOrdered, p.accent),
    StudioMarkdownBlockKind.unorderedList => (LucideIcons.list, p.accent),
    StudioMarkdownBlockKind.taskList => (LucideIcons.listChecks, p.positive),
    StudioMarkdownBlockKind.alert => switch (block.alertKind) {
        StudioAlertKind.note => (LucideIcons.info, p.accent),
        StudioAlertKind.tip => (LucideIcons.lightbulb, p.positive),
        StudioAlertKind.important => (LucideIcons.sparkles, p.accent),
        StudioAlertKind.warning => (LucideIcons.triangleAlert, p.warning),
        StudioAlertKind.caution => (LucideIcons.circleAlert, p.danger),
      },
    StudioMarkdownBlockKind.quote => (LucideIcons.quote, p.muted),
    StudioMarkdownBlockKind.details => (LucideIcons.fileText, p.accent),
    StudioMarkdownBlockKind.image => (LucideIcons.image, p.accent),
    StudioMarkdownBlockKind.thinking => (LucideIcons.brain, p.muted),
    StudioMarkdownBlockKind.math => (LucideIcons.sigma, p.accent),
    StudioMarkdownBlockKind.heading ||
    StudioMarkdownBlockKind.paragraph ||
    StudioMarkdownBlockKind.divider =>
      (LucideIcons.fileText, p.muted),
  };
}

String _resolveBlockExplainPrompt(
  StudioMarkdownBlock block,
  StudioMarkdownLabels labels,
  String title,
) {
  return switch (block.kind) {
    StudioMarkdownBlockKind.table => labels.summarizeTablePrompt(block.rawContent),
    StudioMarkdownBlockKind.alert || StudioMarkdownBlockKind.quote =>
      labels.explainAlertPrompt(block.rawContent.isNotEmpty ? block.rawContent : (block.nativeTitle ?? title)),
    StudioMarkdownBlockKind.image => labels.explainVisualPrompt(title),
    StudioMarkdownBlockKind.code
        when block.codeKind == StudioCodeBlockKind.svg || block.codeKind == StudioCodeBlockKind.mermaid =>
      labels.explainVisualPrompt(title),
    StudioMarkdownBlockKind.math => labels.explainMathPrompt(block.rawContent),
    _ => labels.explainBlockPrompt(
        title.isNotEmpty ? title : resolveStudioMarkdownTriggerTitle(block, labels),
        block.rawContent,
      ),
  };
}

String _suggestSvgFilename(String title) {
  final cleaned = title.trim().replaceAll(RegExp(r'[^\w\u4e00-\u9fff.-]+'), '_');
  if (cleaned.isEmpty) return 'diagram.svg';
  return cleaned.toLowerCase().endsWith('.svg') ? cleaned : '$cleaned.svg';
}

/// Opens a centered [StudioContentDialog] that lazily parses and renders [block].
Future<void> showStudioMarkdownBlockModal(
  BuildContext context, {
  required StudioMarkdownBlock block,
  StudioMarkdownLabels labels = const StudioMarkdownLabels(),
  String? monoFontFamily,
  StudioMarkdownSvgBuilder? svgBuilder,
  StudioMarkdownContentBuilder? nestedMarkdownBuilder,
  ValueChanged<String>? onLinkTap,
  ValueChanged<String>? onFillPrompt,
  StudioMarkdownSaveFile? onSaveFile,
  TextStyle? baseTextStyle,
}) {
  final skin = StudioSkinScope.of(context);
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => StudioSkinScope(
      skin: skin,
      child: _StudioMarkdownBlockDialog(
        dialogContext: ctx,
        block: block,
        labels: labels,
        monoFontFamily: monoFontFamily,
        svgBuilder: svgBuilder,
        nestedMarkdownBuilder: nestedMarkdownBuilder,
        onLinkTap: onLinkTap,
        onFillPrompt: onFillPrompt,
        onSaveFile: onSaveFile,
        baseTextStyle: baseTextStyle,
      ),
    ),
  );
}

class _StudioMarkdownBlockDialog extends StatefulWidget {
  const _StudioMarkdownBlockDialog({
    required this.dialogContext,
    required this.block,
    required this.labels,
    this.monoFontFamily,
    this.svgBuilder,
    this.nestedMarkdownBuilder,
    this.onLinkTap,
    this.onFillPrompt,
    this.onSaveFile,
    this.baseTextStyle,
  });

  final BuildContext dialogContext;
  final StudioMarkdownBlock block;
  final StudioMarkdownLabels labels;
  final String? monoFontFamily;
  final StudioMarkdownSvgBuilder? svgBuilder;
  final StudioMarkdownContentBuilder? nestedMarkdownBuilder;
  final ValueChanged<String>? onLinkTap;
  final ValueChanged<String>? onFillPrompt;
  final StudioMarkdownSaveFile? onSaveFile;
  final TextStyle? baseTextStyle;

  @override
  State<_StudioMarkdownBlockDialog> createState() => _StudioMarkdownBlockDialogState();
}

class _StudioMarkdownBlockDialogState extends State<_StudioMarkdownBlockDialog> {
  final ValueNotifier<bool> _configSaveForm = ValueNotifier<bool>(false);
  StudioTableData? _parsedTable;

  @override
  void initState() {
    super.initState();
    _configSaveForm.addListener(_onSaveFormToggle);
  }

  @override
  void dispose() {
    _configSaveForm.removeListener(_onSaveFormToggle);
    _configSaveForm.dispose();
    super.dispose();
  }

  void _onSaveFormToggle() {
    if (mounted) setState(() {});
  }

  void _closeAndFillPrompt(String prompt) {
    Navigator.of(widget.dialogContext).pop();
    widget.onFillPrompt?.call(prompt);
  }

  StudioTableData _ensureTableData() {
    return _parsedTable ??= parseStudioMarkdownTable(widget.block.rawContent);
  }

  List<Widget> _buildActions(StudioSkinPalette p, String title) {
    final block = widget.block;
    final labels = widget.labels;
    final actions = <Widget>[];
    final isConfig = block.kind == StudioMarkdownBlockKind.code && block.codeKind == StudioCodeBlockKind.config;
    final isCommand = block.kind == StudioMarkdownBlockKind.code && block.codeKind == StudioCodeBlockKind.command;
    final isSvg = block.kind == StudioMarkdownBlockKind.code && block.codeKind == StudioCodeBlockKind.svg;
    final isMermaid = block.kind == StudioMarkdownBlockKind.code && block.codeKind == StudioCodeBlockKind.mermaid;
    final exportSvg = isSvg
        ? sanitizeStudioSvg(block.rawContent, currentColorHex: p.isDark ? '#F3F6FC' : '#1A1A1A')
        : (isMermaid ? renderStudioMermaidToSvg(block.rawContent, isDark: p.isDark) : null);
    final isTable = block.kind == StudioMarkdownBlockKind.table;
    final isImage = block.kind == StudioMarkdownBlockKind.image;

    if (isConfig && _configSaveForm.value) {
      // Save-As form supplies its own Back / Save File controls inline.
      return [
        StudioButton(
          onPressed: () => Navigator.of(widget.dialogContext).pop(),
          child: Text(labels.close),
        ),
      ];
    }

    if (isConfig && widget.onSaveFile != null) {
      actions.add(
        StudioButton(
          onPressed: () => _configSaveForm.value = true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(LucideIcons.download, size: 13.5),
              const SizedBox(width: 6),
              Text(labels.saveAsFile),
            ],
          ),
        ),
      );
    }

    if (isTable && widget.onSaveFile != null) {
      actions.add(
        StudioButton(
          onPressed: () {
            final data = _ensureTableData();
            final csv = serializeStudioTableCsv(data);
            widget.onSaveFile!.call('table.csv', csv, mimeType: 'text/csv;charset=utf-8');
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(LucideIcons.download, size: 13.5),
              const SizedBox(width: 6),
              Text(labels.exportCsv),
            ],
          ),
        ),
      );
    }

    if (exportSvg != null && exportSvg.isNotEmpty && widget.onSaveFile != null) {
      actions.add(
        StudioButton(
          onPressed: () {
            widget.onSaveFile!.call(
              _suggestSvgFilename(title),
              exportSvg,
              mimeType: 'image/svg+xml;charset=utf-8',
            );
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(LucideIcons.download, size: 13.5),
              const SizedBox(width: 6),
              Text(labels.saveSvg),
            ],
          ),
        ),
      );
    }

    final copyPayload = isImage
        ? block.imageUrl
        : (isTable ? serializeStudioTableTsv(_ensureTableData()) : block.rawContent);
    if (copyPayload.isNotEmpty) {
      actions.add(
        StudioMarkdownCopyButton(
          payload: copyPayload,
          label: isImage ? labels.copyUrl : labels.copy,
          copiedLabel: labels.copied,
        ),
      );
    }

    if (isCommand && widget.onFillPrompt != null) {
      actions.add(
        Tooltip(
          message: labels.runCommandTooltip,
          child: StudioButton(
            onPressed: () => _closeAndFillPrompt(
              labels.runCommandPrompt(block.rawContent, highRisk: block.isHighRiskCommand),
            ),
            child: Icon(
              LucideIcons.play,
              size: 14,
              color: block.isHighRiskCommand ? p.warning : p.accent,
            ),
          ),
        ),
      );
    }

    if (widget.onFillPrompt != null) {
      actions.add(
        StudioMarkdownHelpButton(
          tooltip: labels.explainTooltip,
          onPressed: () => _closeAndFillPrompt(_resolveBlockExplainPrompt(block, labels, title)),
        ),
      );
    }

    actions.add(
      StudioFilledButton(
        onPressed: () => Navigator.of(widget.dialogContext).pop(),
        child: Text(labels.close),
      ),
    );
    return actions;
  }

  Widget _buildBody(String title) {
    final block = widget.block;
    final labels = widget.labels;
    final fillItem = widget.onFillPrompt != null
        ? (String text) => _closeAndFillPrompt(labels.explainItemPrompt(text))
        : null;

    return switch (block.kind) {
      StudioMarkdownBlockKind.table => _TableModalView(
          data: _ensureTableData(),
          monoFontFamily: widget.monoFontFamily,
          onLinkTap: widget.onLinkTap,
        ),
      StudioMarkdownBlockKind.code => switch (block.codeKind) {
          StudioCodeBlockKind.diff => StudioDiffModalView(
              rawContent: block.rawContent,
              labels: labels,
              monoFontFamily: widget.monoFontFamily,
            ),
          StudioCodeBlockKind.command => StudioCommandModalView(
              rawContent: block.rawContent,
              isHighRisk: block.isHighRiskCommand,
              labels: labels,
              monoFontFamily: widget.monoFontFamily,
              onRunLine: widget.onFillPrompt != null
                  ? (line) => _closeAndFillPrompt(
                        labels.runCommandPrompt(line, highRisk: block.isHighRiskCommand),
                      )
                  : null,
            ),
          StudioCodeBlockKind.config => StudioConfigModalView(
              rawContent: block.rawContent,
              language: block.language,
              suggestedFilename: suggestStudioConfigFilename(title, block.language),
              labels: labels,
              saveFormNotifier: _configSaveForm,
              monoFontFamily: widget.monoFontFamily,
              onSaveFile: widget.onSaveFile,
            ),
          StudioCodeBlockKind.tree => StudioTreeModalView(
              rawContent: block.rawContent,
              labels: labels,
              monoFontFamily: widget.monoFontFamily,
            ),
          StudioCodeBlockKind.svg => StudioSvgModalView(
              rawContent: block.rawContent,
              renderedSvg: sanitizeStudioSvg(
                block.rawContent,
                currentColorHex: StudioSkinScope.of(context).palette.isDark ? '#F3F6FC' : '#1A1A1A',
              ),
              sourceLanguage: 'svg',
              labels: labels,
              monoFontFamily: widget.monoFontFamily,
              svgBuilder: widget.svgBuilder,
            ),
          StudioCodeBlockKind.mermaid => () {
              final compiled = renderStudioMermaidToSvg(
                block.rawContent,
                isDark: StudioSkinScope.of(context).palette.isDark,
              );
              return StudioSvgModalView(
                rawContent: block.rawContent,
                renderedSvg: compiled,
                sourceLanguage: 'mermaid',
                labels: labels,
                monoFontFamily: widget.monoFontFamily,
                svgBuilder: compiled != null ? widget.svgBuilder : null,
              );
            }(),
          StudioCodeBlockKind.code => StudioCodeModalView(
              rawContent: block.rawContent,
              language: block.language,
              monoFontFamily: widget.monoFontFamily,
            ),
        },
      StudioMarkdownBlockKind.orderedList => _OrderedStepModalView(
          rawContent: block.rawContent,
          labels: labels,
          baseTextStyle: widget.baseTextStyle,
          monoFontFamily: widget.monoFontFamily,
          onLinkTap: widget.onLinkTap,
          onExplainStep: fillItem,
        ),
      StudioMarkdownBlockKind.unorderedList => _UnorderedCardModalView(
          rawContent: block.rawContent,
          labels: labels,
          baseTextStyle: widget.baseTextStyle,
          monoFontFamily: widget.monoFontFamily,
          onLinkTap: widget.onLinkTap,
          onExplainItem: fillItem,
        ),
      StudioMarkdownBlockKind.alert || StudioMarkdownBlockKind.quote => _AlertQuoteModalView(
          block: block,
          labels: labels,
          baseTextStyle: widget.baseTextStyle,
          monoFontFamily: widget.monoFontFamily,
          nestedMarkdownBuilder: widget.nestedMarkdownBuilder,
          onLinkTap: widget.onLinkTap,
        ),
      StudioMarkdownBlockKind.details => _DetailsModalView(
          rawContent: block.rawContent,
          labels: labels,
          baseTextStyle: widget.baseTextStyle,
          monoFontFamily: widget.monoFontFamily,
          nestedMarkdownBuilder: widget.nestedMarkdownBuilder,
          onLinkTap: widget.onLinkTap,
        ),
      StudioMarkdownBlockKind.thinking => StudioWell(
          padding: const EdgeInsets.all(12),
          backgroundColor: StudioSkinScope.of(context).palette.wellSurface,
          borderColor: StudioSkinScope.of(context).palette.border,
          depth: 0.25,
          child: _DetailsModalView(
            rawContent: block.rawContent,
            labels: labels,
            baseTextStyle: widget.baseTextStyle,
            monoFontFamily: widget.monoFontFamily,
            nestedMarkdownBuilder: widget.nestedMarkdownBuilder,
            onLinkTap: widget.onLinkTap,
          ),
        ),
      StudioMarkdownBlockKind.image => StudioImageModalView(
          url: block.imageUrl,
          alt: block.imageAlt,
          labels: labels,
        ),
      StudioMarkdownBlockKind.math => StudioMathModalView(
          rawContent: block.rawContent,
          labels: labels,
          monoFontFamily: widget.monoFontFamily,
        ),
      StudioMarkdownBlockKind.taskList => block.taskList != null
          ? _TaskListModalView(
              taskList: block.taskList!,
              labels: labels,
              baseTextStyle: widget.baseTextStyle,
              monoFontFamily: widget.monoFontFamily,
              onLinkTap: widget.onLinkTap,
              onExplainItem: fillItem,
            )
          : const SizedBox.shrink(),
      StudioMarkdownBlockKind.heading ||
      StudioMarkdownBlockKind.paragraph ||
      StudioMarkdownBlockKind.divider =>
        const SizedBox.shrink(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    final title = resolveStudioMarkdownTriggerTitle(widget.block, widget.labels);
    final (icon, accent) = resolveStudioMarkdownBlockVisual(widget.block, p);
    return StudioContentDialog(
      constraints: const BoxConstraints(maxWidth: 760, maxHeight: 640),
      title: Row(
        children: [
          Icon(icon, size: 17, color: accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          if (widget.block.kind == StudioMarkdownBlockKind.code && widget.block.language.isNotEmpty) ...[
            const SizedBox(width: 8),
            StudioSurfaceBadge(
              accentColor: accent,
              radius: 5,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                widget.block.language,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: accent,
                  fontFamily: widget.monoFontFamily,
                ),
              ),
            ),
          ],
        ],
      ),
      content: _buildBody(title),
      actions: _buildActions(p, title),
    );
  }
}

/// Opens a centered [StudioContentDialog] displaying an extracted GFM task checklist (#9).
Future<void> showStudioMarkdownTaskListModal(
  BuildContext context, {
  required StudioMarkdownTaskList taskList,
  StudioMarkdownLabels labels = const StudioMarkdownLabels(),
  TextStyle? baseTextStyle,
  String? monoFontFamily,
  ValueChanged<String>? onLinkTap,
  ValueChanged<String>? onFillPrompt,
}) {
  final skin = StudioSkinScope.of(context);
  final p = skin.palette;
  final title = taskList.title.trim().isNotEmpty ? taskList.title.trim() : labels.taskListBlock;
  final copyPayload = taskList.items.map((it) => '${it.checked ? "[x]" : "[ ]"} ${it.text}').join('\n');

  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => StudioSkinScope(
      skin: skin,
      child: StudioContentDialog(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 560),
        title: Row(
          children: [
            Icon(
              LucideIcons.listChecks,
              size: 17,
              color: taskList.doneCount == taskList.totalCount && taskList.totalCount > 0 ? p.positive : p.accent,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)),
          ],
        ),
        content: _TaskListModalView(
          taskList: taskList,
          labels: labels,
          baseTextStyle: baseTextStyle,
          monoFontFamily: monoFontFamily,
          onLinkTap: onLinkTap,
          onExplainItem: onFillPrompt != null
              ? (itemText) {
                  Navigator.of(ctx).pop();
                  onFillPrompt(labels.explainItemPrompt(itemText));
                }
              : null,
        ),
        actions: [
          if (copyPayload.isNotEmpty)
            StudioMarkdownCopyButton(
              payload: copyPayload,
              label: labels.copy,
              copiedLabel: labels.copied,
            ),
          if (onFillPrompt != null)
            StudioMarkdownHelpButton(
              tooltip: labels.explainTooltip,
              onPressed: () {
                Navigator.of(ctx).pop();
                onFillPrompt(labels.explainBlockPrompt(title, copyPayload));
              },
            ),
          StudioFilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(labels.close),
          ),
        ],
      ),
    ),
  );
}

/// Opens a compact centered [StudioContentDialog] displaying a single GFM footnote definition.
Future<void> showStudioMarkdownFootnoteModal(
  BuildContext context, {
  required String id,
  required String body,
  StudioMarkdownLabels labels = const StudioMarkdownLabels(),
  TextStyle? baseTextStyle,
  String? monoFontFamily,
  ValueChanged<String>? onLinkTap,
  ValueChanged<String>? onFillPrompt,
}) {
  final skin = StudioSkinScope.of(context);
  final p = skin.palette;
  final title = labels.footnoteTitle(id);
  final effectiveStyle = baseTextStyle ?? TextStyle(fontSize: 13.5, color: p.ink, height: 1.5);

  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => StudioSkinScope(
      skin: skin,
      child: StudioContentDialog(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 420),
        title: Row(
          children: [
            Icon(LucideIcons.bookmark, size: 16, color: p.accent),
            const SizedBox(width: 8),
            Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)),
          ],
        ),
        content: SingleChildScrollView(
          child: SelectionArea(
            child: buildStudioInlineRichText(
              ctx,
              text: body,
              baseStyle: effectiveStyle,
              monoFontFamily: monoFontFamily,
              imageFallbackLabel: labels.imageBlock,
              onLinkTap: onLinkTap,
            ),
          ),
        ),
        actions: [
          if (body.isNotEmpty)
            StudioMarkdownCopyButton(
              payload: body,
              label: labels.copy,
              copiedLabel: labels.copied,
            ),
          if (onFillPrompt != null)
            StudioMarkdownHelpButton(
              tooltip: labels.explainTooltip,
              onPressed: () {
                Navigator.of(ctx).pop();
                onFillPrompt(labels.explainItemPrompt(body));
              },
            ),
          StudioFilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(labels.close),
          ),
        ],
      ),
    ),
  );
}

class _TableModalView extends StatefulWidget {
  const _TableModalView({
    required this.data,
    this.monoFontFamily,
    this.onLinkTap,
  });

  final StudioTableData data;
  final String? monoFontFamily;
  final ValueChanged<String>? onLinkTap;

  @override
  State<_TableModalView> createState() => _TableModalViewState();
}

class _TableModalViewState extends State<_TableModalView> {
  int? _sortColumn;
  int _sortDir = 0;

  void _toggleSort(int col) {
    setState(() {
      if (_sortColumn != col) {
        _sortColumn = col;
        _sortDir = 1;
      } else if (_sortDir == 1) {
        _sortDir = -1;
      } else {
        _sortColumn = null;
        _sortDir = 0;
      }
    });
  }

  static final RegExp _kNumRe = RegExp(r'^-?\d+(?:\.\d+)?%?$');

  int _compareCells(String a, String b) {
    final ta = stripStudioInlineMarkers(a);
    final tb = stripStudioInlineMarkers(b);
    if (_kNumRe.hasMatch(ta) && _kNumRe.hasMatch(tb)) {
      final na = double.parse(ta.replaceAll('%', ''));
      final nb = double.parse(tb.replaceAll('%', ''));
      return na.compareTo(nb);
    }
    return ta.toLowerCase().compareTo(tb.toLowerCase());
  }

  List<List<String>> _sortedRows() {
    final col = _sortColumn;
    if (col == null || _sortDir == 0) return widget.data.rows;
    final copy = List<List<String>>.of(widget.data.rows);
    copy.sort((a, b) => _sortDir * _compareCells(a[col], b[col]));
    return copy;
  }

  Widget _buildCellContent(BuildContext context, String raw, StudioSkinPalette p) {
    final trimmed = raw.trim();
    final plain = stripStudioInlineMarkers(trimmed);
    final lower = plain.toLowerCase();
    final isPass = plain.contains('✅') || lower == 'pass' || plain == '通过' || plain == '成功';
    final isFail = plain.contains('❌') || lower == 'fail' || plain == '失败' || plain == '错误';
    final isWarn = plain.contains('⚠') || lower == 'warn' || plain == '警告';
    if (isPass || isFail || isWarn) {
      final color = isPass ? p.positive : (isFail ? p.danger : p.warning);
      return StudioSurfaceBadge(
        accentColor: color,
        radius: 999,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(plain, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
      );
    }
    final pctMatch = RegExp(r'^(\d+(?:\.\d+)?)%$').firstMatch(plain);
    if (pctMatch != null) {
      final pct = double.parse(pctMatch.group(1)!).clamp(0.0, 100.0);
      return SizedBox(
        width: 112,
        child: Row(
          children: [
            Expanded(child: StudioProgressBar(value: pct, strokeWidth: 6)),
            const SizedBox(width: 6),
            Text(
              plain,
              style: TextStyle(fontSize: 12, color: p.ink, fontFamily: widget.monoFontFamily),
            ),
          ],
        ),
      );
    }
    final checkboxMatch = RegExp(r'^\[([ xX])\]\s*(.*)$').firstMatch(trimmed);
    if (checkboxMatch != null) {
      final checked = checkboxMatch.group(1)!.toLowerCase() == 'x';
      final rest = checkboxMatch.group(2)!.trim();
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            checked ? LucideIcons.circleCheck : LucideIcons.circle,
            size: 14.5,
            color: checked ? p.positive : p.muted,
          ),
          if (rest.isNotEmpty) ...[
            const SizedBox(width: 6),
            Flexible(
              child: buildStudioInlineRichText(
                context,
                text: rest,
                baseStyle: TextStyle(fontSize: 12.5, color: checked ? p.inkSecondary : p.ink, height: 1.4),
                monoFontFamily: widget.monoFontFamily,
                onLinkTap: widget.onLinkTap,
              ),
            ),
          ],
        ],
      );
    }
    return buildStudioInlineRichText(
      context,
      text: trimmed,
      baseStyle: TextStyle(fontSize: 12.5, color: p.ink, height: 1.4),
      monoFontFamily: widget.monoFontFamily,
      onLinkTap: widget.onLinkTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    if (widget.data.headers.isEmpty) {
      return const SizedBox.shrink();
    }
    final rows = _sortedRows();
    return SingleChildScrollView(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: StudioWell(
          padding: EdgeInsets.zero,
          backgroundColor: p.surface,
          borderColor: p.border,
          depth: 0.35,
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: TableBorder.symmetric(
              inside: BorderSide(color: p.border.withValues(alpha: 0.65), width: 0.5),
            ),
            children: [
              TableRow(
                decoration: BoxDecoration(color: p.wellSurface),
                children: List.generate(widget.data.headers.length, (col) {
                  final active = _sortColumn == col;
                  final sortIcon = !active
                      ? LucideIcons.arrowUpDown
                      : (_sortDir == 1 ? LucideIcons.arrowUp : LucideIcons.arrowDown);
                  return HoverButton(
                    onPressed: () => _toggleSort(col),
                    builder: (_, states) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      color: states.contains(WidgetState.hovered) ? p.accent.withValues(alpha: 0.08) : null,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            stripStudioInlineMarkers(widget.data.headers[col]),
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.ink),
                          ),
                          const SizedBox(width: 5),
                          Icon(sortIcon, size: 12, color: active ? p.accent : p.muted),
                        ],
                      ),
                    ),
                  );
                }),
              ),
              for (var r = 0; r < rows.length; r++)
                TableRow(
                  decoration: BoxDecoration(
                    color: r.isOdd ? p.wellSurface.withValues(alpha: 0.45) : p.surface,
                  ),
                  children: List.generate(widget.data.headers.length, (col) {
                    final align = widget.data.alignments[col];
                    final alignment = switch (align) {
                      StudioTableAlign.center => Alignment.center,
                      StudioTableAlign.right => Alignment.centerRight,
                      StudioTableAlign.left => Alignment.centerLeft,
                    };
                    return Container(
                      alignment: alignment,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: _buildCellContent(context, rows[r][col], p),
                    );
                  }),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Stepper ordered list modal (#7) with vertical connectors, local checkmark toggle, and per-step `?`.
class _OrderedStepModalView extends StatefulWidget {
  const _OrderedStepModalView({
    required this.rawContent,
    required this.labels,
    this.baseTextStyle,
    this.monoFontFamily,
    this.onLinkTap,
    this.onExplainStep,
  });

  final String rawContent;
  final StudioMarkdownLabels labels;
  final TextStyle? baseTextStyle;
  final String? monoFontFamily;
  final ValueChanged<String>? onLinkTap;
  final ValueChanged<String>? onExplainStep;

  @override
  State<_OrderedStepModalView> createState() => _OrderedStepModalViewState();
}

class _OrderedStepModalViewState extends State<_OrderedStepModalView> {
  late final List<StudioListItem> _items = parseStudioMarkdownListItems(widget.rawContent, ordered: true);
  final Set<int> _doneSteps = <int>{};

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    final baseStyle = widget.baseTextStyle ?? TextStyle(fontSize: 13.5, color: p.ink, height: 1.5);
    return SingleChildScrollView(
      child: SelectionArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < _items.length; i++)
              _buildStepRow(i, _items[i], p, baseStyle, isLast: i == _items.length - 1),
          ],
        ),
      ),
    );
  }

  Widget _buildStepRow(
    int idx,
    StudioListItem item,
    StudioSkinPalette p,
    TextStyle baseStyle, {
    required bool isLast,
  }) {
    final done = _doneSteps.contains(idx);
    final isNested = item.depth > 0;
    void toggle() => setState(() {
          if (done) {
            _doneSteps.remove(idx);
          } else {
            _doneSteps.add(idx);
          }
        });
    return Padding(
      padding: EdgeInsets.only(left: item.depth * 20.0),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 24,
              child: Column(
                children: [
                  StudioCheckbox(
                    checked: done,
                    semanticLabel: '${item.marker}. ${stripStudioInlineMarkers(item.text)}',
                    onChanged: (_) => toggle(),
                  ),
                  if (!isLast && !isNested)
                    Expanded(
                      child: Container(
                        width: 1.5,
                        margin: const EdgeInsets.symmetric(vertical: 3),
                        color: done ? p.positive.withValues(alpha: 0.45) : p.border,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12, top: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(
                        '${item.marker}.',
                        style: baseStyle.copyWith(
                          fontWeight: FontWeight.w600,
                          color: done ? p.muted : p.accent,
                          fontFamily: widget.monoFontFamily,
                        ),
                      ),
                    ),
                    Expanded(
                      child: buildStudioInlineRichText(
                        context,
                        text: item.text,
                        baseStyle: done
                            ? baseStyle.copyWith(color: p.muted, decoration: TextDecoration.lineThrough)
                            : baseStyle,
                        monoFontFamily: widget.monoFontFamily,
                        onLinkTap: widget.onLinkTap,
                      ),
                    ),
                    if (widget.onExplainStep != null) ...[
                      const SizedBox(width: 6),
                      StudioMarkdownHelpButton(
                        tooltip: widget.labels.explainTooltip,
                        compact: true,
                        onPressed: () => widget.onExplainStep!(stripStudioInlineMarkers(item.text)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupedBullet {
  _GroupedBullet(this.item);

  final StudioListItem item;
  final List<StudioListItem> children = <StudioListItem>[];
}

/// Style A card-based unordered list modal (#8) highlighting `**Title**: description` items and nested children.
class _UnorderedCardModalView extends StatefulWidget {
  const _UnorderedCardModalView({
    required this.rawContent,
    required this.labels,
    this.baseTextStyle,
    this.monoFontFamily,
    this.onLinkTap,
    this.onExplainItem,
  });

  final String rawContent;
  final StudioMarkdownLabels labels;
  final TextStyle? baseTextStyle;
  final String? monoFontFamily;
  final ValueChanged<String>? onLinkTap;
  final ValueChanged<String>? onExplainItem;

  @override
  State<_UnorderedCardModalView> createState() => _UnorderedCardModalViewState();
}

class _UnorderedCardModalViewState extends State<_UnorderedCardModalView> {
  late final List<_GroupedBullet> _groups = _groupItems(
    parseStudioMarkdownListItems(widget.rawContent, ordered: false),
  );

  static List<_GroupedBullet> _groupItems(List<StudioListItem> items) {
    final out = <_GroupedBullet>[];
    for (final item in items) {
      if (item.depth == 0 || out.isEmpty) {
        out.add(_GroupedBullet(item));
      } else {
        out.last.children.add(item);
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    final baseStyle = widget.baseTextStyle ?? TextStyle(fontSize: 13, color: p.ink, height: 1.45);
    return SingleChildScrollView(
      child: SelectionArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < _groups.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _buildGroupCard(_groups[i], p, baseStyle),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildGroupCard(_GroupedBullet group, StudioSkinPalette p, TextStyle baseStyle) {
    final parts = splitStudioTitledListItem(group.item.text);
    final labelForExplain = parts.title.isNotEmpty ? parts.title : stripStudioInlineMarkers(group.item.text);
    return StudioWell(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      backgroundColor: p.surface,
      borderColor: p.border,
      depth: 0.25,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 6,
            height: 6,
            margin: const EdgeInsets.fromLTRB(0, 7, 10, 0),
            decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (parts.title.isNotEmpty) ...[
                  Text(
                    parts.title,
                    style: baseStyle.copyWith(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.ink),
                  ),
                  const SizedBox(height: 2),
                  buildStudioInlineRichText(
                    context,
                    text: parts.body,
                    baseStyle: baseStyle.copyWith(color: p.inkSecondary),
                    monoFontFamily: widget.monoFontFamily,
                    onLinkTap: widget.onLinkTap,
                  ),
                ] else
                  buildStudioInlineRichText(
                    context,
                    text: parts.body,
                    baseStyle: baseStyle,
                    monoFontFamily: widget.monoFontFamily,
                    onLinkTap: widget.onLinkTap,
                  ),
                if (group.children.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.only(left: 10),
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: p.border, width: 1.5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var c = 0; c < group.children.length; c++) ...[
                          if (c > 0) const SizedBox(height: 4),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 4,
                                height: 4,
                                margin: const EdgeInsets.fromLTRB(0, 8, 8, 0),
                                decoration: BoxDecoration(color: p.muted, shape: BoxShape.circle),
                              ),
                              Expanded(
                                child: buildStudioInlineRichText(
                                  context,
                                  text: group.children[c].text,
                                  baseStyle: baseStyle.copyWith(fontSize: 12.5, color: p.inkSecondary),
                                  monoFontFamily: widget.monoFontFamily,
                                  onLinkTap: widget.onLinkTap,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (widget.onExplainItem != null) ...[
            const SizedBox(width: 6),
            StudioMarkdownHelpButton(
              tooltip: widget.labels.explainTooltip,
              compact: true,
              onPressed: () => widget.onExplainItem!(labelForExplain),
            ),
          ],
        ],
      ),
    );
  }
}

class _AlertQuoteModalView extends StatelessWidget {
  const _AlertQuoteModalView({
    required this.block,
    required this.labels,
    this.baseTextStyle,
    this.monoFontFamily,
    this.nestedMarkdownBuilder,
    this.onLinkTap,
  });

  final StudioMarkdownBlock block;
  final StudioMarkdownLabels labels;
  final TextStyle? baseTextStyle;
  final String? monoFontFamily;
  final StudioMarkdownContentBuilder? nestedMarkdownBuilder;
  final ValueChanged<String>? onLinkTap;

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    final baseStyle = baseTextStyle ?? TextStyle(fontSize: 13.5, color: p.ink, height: 1.55);
    final body = block.rawContent.trim().isNotEmpty ? block.rawContent : (block.nativeTitle ?? '');
    final bodyWidget = body.isEmpty
        ? null
        : (nestedMarkdownBuilder != null
            ? nestedMarkdownBuilder!(context, body)
            : buildStudioInlineRichText(
                context,
                text: body,
                baseStyle: baseStyle,
                monoFontFamily: monoFontFamily,
                imageFallbackLabel: labels.imageBlock,
                onLinkTap: onLinkTap,
              ));

    if (block.kind == StudioMarkdownBlockKind.alert) {
      final severity = switch (block.alertKind) {
        StudioAlertKind.tip => InfoBarSeverity.success,
        StudioAlertKind.warning => InfoBarSeverity.warning,
        StudioAlertKind.caution => InfoBarSeverity.error,
        StudioAlertKind.note || StudioAlertKind.important => InfoBarSeverity.info,
      };
      return SingleChildScrollView(
        child: SelectionArea(
          child: StudioInfoBar(
            severity: severity,
            isLong: true,
            title: Text(block.nativeTitle?.isNotEmpty == true ? block.nativeTitle! : labels.alertTitle(block.alertKind)),
            content: bodyWidget,
          ),
        ),
      );
    }
    return SingleChildScrollView(
      child: SelectionArea(
        child: Container(
          decoration: BoxDecoration(
            color: p.wellSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border(left: BorderSide(color: p.accent, width: 3)),
          ),
          padding: const EdgeInsets.all(14),
          child: bodyWidget ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}

class _DetailsModalView extends StatelessWidget {
  const _DetailsModalView({
    required this.rawContent,
    required this.labels,
    this.baseTextStyle,
    this.monoFontFamily,
    this.nestedMarkdownBuilder,
    this.onLinkTap,
  });

  final String rawContent;
  final StudioMarkdownLabels labels;
  final TextStyle? baseTextStyle;
  final String? monoFontFamily;
  final StudioMarkdownContentBuilder? nestedMarkdownBuilder;
  final ValueChanged<String>? onLinkTap;

  @override
  Widget build(BuildContext context) {
    if (nestedMarkdownBuilder != null) {
      return SingleChildScrollView(child: nestedMarkdownBuilder!(context, rawContent));
    }
    final p = StudioSkinScope.of(context).palette;
    final baseStyle = baseTextStyle ?? TextStyle(fontSize: 13.5, color: p.ink, height: 1.5);
    return SingleChildScrollView(
      child: SelectionArea(
        child: buildStudioInlineRichText(
          context,
          text: rawContent,
          baseStyle: baseStyle,
          monoFontFamily: monoFontFamily,
          imageFallbackLabel: labels.imageBlock,
          onLinkTap: onLinkTap,
        ),
      ),
    );
  }
}

/// Read-only task checklist modal (#9) without percentage text, highlighting the active step.
class _TaskListModalView extends StatelessWidget {
  const _TaskListModalView({
    required this.taskList,
    required this.labels,
    this.baseTextStyle,
    this.monoFontFamily,
    this.onLinkTap,
    this.onExplainItem,
  });

  final StudioMarkdownTaskList taskList;
  final StudioMarkdownLabels labels;
  final TextStyle? baseTextStyle;
  final String? monoFontFamily;
  final ValueChanged<String>? onLinkTap;
  final ValueChanged<String>? onExplainItem;

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    final done = taskList.doneCount;
    final total = taskList.totalCount;
    final pct = total > 0 ? (done * 100.0 / total).clamp(0.0, 100.0) : 0.0;
    final activeIdx = taskList.currentStepIndex;
    final baseStyle = baseTextStyle ?? TextStyle(fontSize: 13, color: p.ink, height: 1.45);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          labels.completedProgress(done, total),
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: done == total && total > 0 ? p.positive : p.inkSecondary,
          ),
        ),
        const SizedBox(height: 6),
        StudioProgressBar(
          value: pct,
          strokeWidth: 7,
          activeColor: done == total && total > 0 ? p.positive : p.accent,
        ),
        const SizedBox(height: 12),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < taskList.items.length; i++)
                  _buildTaskRow(context, taskList.items[i], p, baseStyle, isActive: i == activeIdx),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTaskRow(
    BuildContext context,
    StudioMarkdownTaskItem item,
    StudioSkinPalette p,
    TextStyle baseStyle, {
    required bool isActive,
  }) {
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2, right: 9),
          child: Icon(
            item.checked ? LucideIcons.circleCheck : (isActive ? LucideIcons.circleDot : LucideIcons.circle),
            size: 16,
            color: item.checked ? p.positive : (isActive ? p.accent : p.muted),
          ),
        ),
        Expanded(
          child: buildStudioInlineRichText(
            context,
            text: item.text,
            baseStyle: item.checked
                ? baseStyle.copyWith(color: p.muted, decoration: TextDecoration.lineThrough)
                : (isActive ? baseStyle.copyWith(fontWeight: FontWeight.w600) : baseStyle),
            monoFontFamily: monoFontFamily,
            onLinkTap: onLinkTap,
          ),
        ),
        if (isActive) ...[
          const SizedBox(width: 6),
          StudioSurfaceBadge(
            accentColor: p.accent,
            radius: 999,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            child: Text(
              labels.currentStep,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: p.accent),
            ),
          ),
        ],
        if (onExplainItem != null) ...[
          const SizedBox(width: 4),
          StudioMarkdownHelpButton(
            tooltip: labels.explainTooltip,
            compact: true,
            onPressed: () => onExplainItem!(stripStudioInlineMarkers(item.text)),
          ),
        ],
      ],
    );
    if (!isActive) {
      return Padding(padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 6), child: row);
    }
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        color: p.accent.withValues(alpha: p.isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.accent.withValues(alpha: 0.35)),
      ),
      child: row,
    );
  }
}
