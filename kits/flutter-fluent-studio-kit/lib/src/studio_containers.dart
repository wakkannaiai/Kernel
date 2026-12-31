import 'package:fluent_ui/fluent_ui.dart';
import 'studio_skin.dart';
import 'studio_surfaces.dart';

/// Wraps Fluent UI's real [Expander] inside a [StudioCard] shell with
/// a recessed [StudioWell] content drawer.
class StudioExpander extends StatelessWidget {
  const StudioExpander({
    super.key,
    required this.header,
    required this.content,
    this.leading,
    this.icon,
    this.trailing,
    this.animationCurve,
    this.animationDuration,
    this.direction = ExpanderDirection.down,
    this.initiallyExpanded = false,
    this.onStateChanged,
    this.enabled = true,
    this.contentPadding = const EdgeInsetsDirectional.all(14),
    this.radius = 10.0,
  });

  final Widget header;
  final Widget content;
  final Widget? leading;
  final Widget? icon;
  final Widget? trailing;
  final Curve? animationCurve;
  final Duration? animationDuration;
  final ExpanderDirection direction;
  final bool initiallyExpanded;
  final ValueChanged<bool>? onStateChanged;
  final bool enabled;
  final EdgeInsetsGeometry contentPadding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    return StudioCard(
      padding: EdgeInsets.zero,
      borderRadius: BorderRadius.circular(radius),
      child: Expander(
        header: header,
        content: StudioWell(
          padding: contentPadding,
          borderRadius: BorderRadius.circular((radius - 2).clamp(4.0, 12.0)),
          backgroundColor: p.wellSurface,
          depth: 0.9,
          child: content,
        ),
        leading: leading,
        icon: icon,
        trailing: trailing,
        animationCurve: animationCurve,
        animationDuration: animationDuration,
        direction: direction,
        initiallyExpanded: initiallyExpanded,
        onStateChanged: onStateChanged,
        enabled: enabled,
        headerBackgroundColor: WidgetStateColor.resolveWith(
          (_) => const Color(0x00000000),
        ),
        contentBackgroundColor: const Color(0x00000000),
        contentPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        headerShape: (_) => const RoundedRectangleBorder(side: BorderSide.none),
        contentShape: (_) => const RoundedRectangleBorder(side: BorderSide.none),
      ),
    );
  }
}

/// LSP-compliant [ListTile] subclass supporting both standard and `.selectable`
/// constructors using [StudioCard] via [StudioSkin].
class StudioListTile extends ListTile {
  const StudioListTile({
    super.key,
    super.tileColor,
    super.shape = kDefaultListTileShape,
    super.leading,
    super.title,
    super.subtitle,
    super.trailing,
    super.onPressed,
    super.focusNode,
    super.autofocus = false,
    super.semanticLabel,
    super.cursor,
    super.contentAlignment = CrossAxisAlignment.center,
    super.contentPadding = kDefaultListTilePadding,
    super.margin = kDefaultListTileMargin,
    this.accentColor,
  });

  const StudioListTile.selectable({
    super.key,
    super.tileColor,
    super.shape = kDefaultListTileShape,
    super.leading,
    super.title,
    super.subtitle,
    super.trailing,
    super.onPressed,
    super.focusNode,
    super.autofocus = false,
    super.selected = false,
    super.selectionMode = ListTileSelectionMode.single,
    super.onSelectionChange,
    super.semanticLabel,
    super.cursor,
    super.contentAlignment = CrossAxisAlignment.center,
    super.contentPadding = kDefaultListTilePadding,
    super.margin = kDefaultListTileMargin,
    this.accentColor,
  }) : super.selectable();

  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    final Color accent = accentColor ?? p.accent;
    final bool interactive = onPressed != null || onSelectionChange != null;

    void handleTap() {
      onPressed?.call();
      if (selectionMode != ListTileSelectionMode.none) {
        onSelectionChange?.call(!selected);
      }
    }

    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: HoverButton(
        autofocus: autofocus,
        focusNode: focusNode,
        cursor: cursor,
        semanticLabel: semanticLabel,
        onPressed: interactive ? handleTap : null,
        builder: (context, states) {
          final bool hovered = states.contains(WidgetState.hovered);
          final bool showCard = selected || hovered;

          final Widget innerRow = Row(
            crossAxisAlignment: contentAlignment,
            children: [
              if (selected)
                Container(
                  width: 3,
                  height: 20,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              if (leading != null) ...[
                IconTheme.merge(
                  data: IconThemeData(color: selected ? accent : p.muted, size: 16),
                  child: leading!,
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (title != null)
                      DefaultTextStyle.merge(
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                          color: p.ink,
                        ),
                        child: title!,
                      ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      DefaultTextStyle.merge(
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: p.inkSecondary),
                        child: subtitle!,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 10),
                trailing!,
              ],
            ],
          );

          final Widget tile = showCard
              ? StudioCard(
                  padding: contentPadding,
                  borderRadius: BorderRadius.circular(8),
                  selected: selected,
                  accentColor: accent,
                  backgroundColor: selected
                      ? Color.lerp(p.surface, accent, p.isDark ? 0.14 : 0.08)
                      : null,
                  child: innerRow,
                )
              : Padding(padding: contentPadding, child: innerRow);

          return Semantics(
            selected: selected,
            enabled: interactive,
            child: FocusBorder(
              focused: states.contains(WidgetState.focused),
              child: tile,
            ),
          );
        },
      ),
    );
  }
}

/// LSP-compliant [ContentDialog] subclass rendered inside [StudioCard]
/// with a subtly recessed footer band for actions.
class StudioContentDialog extends ContentDialog {
  const StudioContentDialog({
    super.key,
    super.title,
    super.content,
    super.actions,
    super.style,
    super.constraints = kDefaultContentDialogConstraints,
  });

  @override
  Widget build(BuildContext context) {
    assert(debugCheckHasFluentTheme(context));
    final resolved = ContentDialogTheme.of(context).merge(style);
    final p = StudioSkinScope.of(context).palette;

    return Align(
      alignment: AlignmentDirectional.center,
      child: ConstrainedBox(
        constraints: constraints,
        child: StudioCard(
          borderRadius: BorderRadius.circular(12),
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: Padding(
                  padding: resolved.padding ?? const EdgeInsets.all(22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title != null)
                        Padding(
                          padding: resolved.titlePadding ?? const EdgeInsets.only(bottom: 10),
                          child: DefaultTextStyle.merge(
                            style: (resolved.titleStyle ?? const TextStyle()).copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: p.ink,
                            ),
                            child: title!,
                          ),
                        ),
                      if (content != null)
                        Flexible(
                          child: Padding(
                            padding: resolved.bodyPadding ?? EdgeInsets.zero,
                            child: DefaultTextStyle.merge(
                              style: (resolved.bodyStyle ?? const TextStyle()).copyWith(
                                fontSize: 13.5,
                                color: p.ink,
                                height: 1.45,
                              ),
                              child: content!,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (actions != null && actions!.isNotEmpty)
                Container(
                  padding: resolved.actionsPadding ?? const EdgeInsets.fromLTRB(20, 14, 20, 16),
                  decoration: BoxDecoration(
                    color: p.wellSurface,
                    border: Border(top: BorderSide(color: p.border)),
                  ),
                  child: actions!.length == 1
                      ? Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: actions!.first,
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(actions!.length, (i) {
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsetsDirectional.only(
                                  end: i == actions!.length - 1
                                      ? 0
                                      : (resolved.actionsSpacing ?? 8),
                                ),
                                child: actions![i],
                              ),
                            );
                          }),
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
