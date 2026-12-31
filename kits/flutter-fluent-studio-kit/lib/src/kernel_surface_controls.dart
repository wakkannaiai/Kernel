import 'package:fluent_ui/fluent_ui.dart';

import 'kernel_binding.dart';
import 'kernel_box.dart';
import 'kernel_control_helpers.dart';
import 'kernel_handler.dart';
import 'kernel_mask.dart';
import 'kernel_material.dart';
import 'kernel_messaging.dart';
import 'kernel_metadata.dart';
import 'kernel_node_factory.dart';
import 'kernel_runtime_types.dart';
import 'kernel_state.dart';
import 'kernel_style.dart';
import 'studio_containers.dart';
import 'studio_skin.dart';
import 'studio_surfaces.dart';

/// Framework-agnostic card surface adapter automatically registered with `KernelRuntimeController`.
///
/// Uses the orthogonal `KernelNode` (`box`/`mask`/`material`/`style`) pipeline when
/// descriptor objects are supplied; otherwise delegates cleanly to internal `StudioCard`.
class KernelCard extends StatelessWidget {
  const KernelCard({
    super.key,
    required this.child,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.box,
    this.mask,
    this.material,
    this.style,
    this.stateMachine,
    this.dataSource,
    this.bindings = const <IDataBindable>[],
    this.commandBus,
    this.messageBus,
    this.handlers = const <IHandler>[],
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = const BorderRadius.all(Radius.circular(10)),
    this.accentColor,
    this.selected = false,
    this.beamHighlight = false,
    this.cornerOrnament = false,
    this.glassBanner = false,
    this.elevated = true,
    this.ignoreDefaultMaterial = false,
    this.texture,
  });

  final Widget child;
  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
  final IBox? box;
  final IMask? mask;
  final IMaterial? material;
  final IStylable? style;
  final IStatable? stateMachine;
  final IDataSource? dataSource;
  final List<IDataBindable> bindings;
  final ICommandable? commandBus;
  final IMessageBus? messageBus;
  final List<IHandler> handlers;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final Color? borderColor;
  final BorderRadiusGeometry borderRadius;
  final Color? accentColor;
  final bool selected;
  final bool beamHighlight;
  final bool cornerOrnament;
  final bool glassBanner;
  final bool elevated;
  final bool ignoreDefaultMaterial;
  final StudioSurfaceTextureSpec? texture;

  @override
  Widget build(BuildContext context) {
    final resolvedId = resolveKernelControlId(
      id: id,
      key: key,
      label: label,
      fallbackPrefix: 'kernel_card',
    );
    final useOrthogonal = box != null || mask != null || style != null;

    if (useOrthogonal) {
      final Widget body = (box == null && padding != EdgeInsets.zero)
          ? Padding(padding: padding, child: child)
          : child;
      final Widget node = buildKernelControlNode(
        id: resolvedId,
        component: 'KernelCard',
        role: KernelNodeRole.region,
        label: normalizeKernelText(label),
        prompt: normalizeKernelText(prompt),
        sourceRef: normalizeKernelText(sourceRef),
        bindKey: normalizeKernelText(bindKey),
        metadata: metadata,
        box: box,
        mask: mask,
        material: material,
        style: style,
        stateMachine: stateMachine,
        dataSource: dataSource,
        bindings: bindings,
        commandBus: commandBus,
        messageBus: messageBus,
        handlers: handlers,
        stateReader: () => KernelNodeStateSnapshot(
          visible: true,
          selected: selected ? true : null,
        ),
        child: body,
      );
      if (margin != null) return Padding(padding: margin!, child: node);
      return node;
    }

    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelCard',
      role: KernelNodeRole.region,
      label: normalizeKernelText(label),
      prompt: normalizeKernelText(prompt),
      sourceRef: normalizeKernelText(sourceRef),
      bindKey: normalizeKernelText(bindKey),
      metadata: metadata,
      stateMachine: stateMachine,
      dataSource: dataSource,
      bindings: bindings,
      commandBus: commandBus,
      messageBus: messageBus,
      handlers: handlers,
      stateReader: () => KernelNodeStateSnapshot(
        visible: true,
        selected: selected ? true : null,
      ),
      child: StudioCard(
        padding: padding,
        margin: margin,
        backgroundColor: backgroundColor,
        borderColor: borderColor,
        borderRadius: borderRadius,
        accentColor: accentColor,
        selected: selected,
        beamHighlight: beamHighlight,
        cornerOrnament: cornerOrnament,
        glassBanner: glassBanner,
        elevated: elevated,
        ignoreDefaultMaterial: ignoreDefaultMaterial,
        texture: texture,
        material: material,
        child: child,
      ),
    );
  }
}

/// Framework-agnostic recessed cavity adapter wrapping internal `StudioWell`.
class KernelWell extends StatelessWidget {
  const KernelWell({
    super.key,
    required this.child,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.padding = const EdgeInsets.all(12),
    this.margin,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
    this.accentColor,
    this.depth = 1.0,
    this.width,
    this.isInput = false,
    this.texture,
    this.material,
  });

  final Widget child;
  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final Color? borderColor;
  final BorderRadiusGeometry borderRadius;
  final Color? accentColor;
  final double depth;
  final double? width;
  final bool isInput;
  final StudioSurfaceTextureSpec? texture;
  final IMaterial? material;

  @override
  Widget build(BuildContext context) {
    final resolvedId = resolveKernelControlId(
      id: id,
      key: key,
      label: label,
      fallbackPrefix: 'kernel_well',
    );
    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelWell',
      role: KernelNodeRole.group,
      label: normalizeKernelText(label),
      prompt: normalizeKernelText(prompt),
      sourceRef: normalizeKernelText(sourceRef),
      bindKey: normalizeKernelText(bindKey),
      metadata: metadata,
      child: StudioWell(
        padding: padding,
        margin: margin,
        backgroundColor: backgroundColor,
        borderColor: borderColor,
        borderRadius: borderRadius,
        accentColor: accentColor,
        depth: depth,
        width: width,
        isInput: isInput,
        texture: texture,
        material: material,
        child: child,
      ),
    );
  }
}

/// Framework-agnostic chrome bar adapter (headers, toolbars, footers) wrapping `StudioChromeBar`.
class KernelChromeBar extends StatelessWidget {
  const KernelChromeBar({
    super.key,
    required this.child,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.metadata,
    this.surfaceColor,
    this.padding,
    this.width,
    this.border,
    this.blurSigma = 12.0,
  });

  final Widget child;
  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final IRuntimeMetadata? metadata;
  final Color? surfaceColor;
  final EdgeInsetsGeometry? padding;
  final double? width;
  final Border? border;
  final double blurSigma;

  @override
  Widget build(BuildContext context) {
    final resolvedId = resolveKernelControlId(
      id: id,
      key: key,
      label: label,
      fallbackPrefix: 'kernel_chrome_bar',
    );
    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelChromeBar',
      role: KernelNodeRole.region,
      label: normalizeKernelText(label),
      prompt: normalizeKernelText(prompt),
      sourceRef: normalizeKernelText(sourceRef),
      metadata: metadata,
      child: StudioChromeBar(
        surfaceColor: surfaceColor,
        padding: padding,
        width: width,
        border: border,
        blurSigma: blurSigma,
        child: child,
      ),
    );
  }
}

/// Framework-agnostic collapsible panel adapter reporting live `expanded` state.
class KernelExpander extends StatefulWidget {
  const KernelExpander({
    super.key,
    required this.header,
    required this.content,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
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
  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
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
  State<KernelExpander> createState() => _KernelExpanderState();
}

class _KernelExpanderState extends State<KernelExpander> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final resolvedId = resolveKernelControlId(
      id: widget.id,
      key: widget.key,
      label: widget.label,
      fallbackPrefix: 'kernel_expander',
    );
    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelExpander',
      role: KernelNodeRole.region,
      label: normalizeKernelText(widget.label),
      prompt: normalizeKernelText(widget.prompt),
      sourceRef: normalizeKernelText(widget.sourceRef),
      bindKey: normalizeKernelText(widget.bindKey),
      metadata: widget.metadata,
      stateReader: () => KernelNodeStateSnapshot(
        visible: true,
        enabled: widget.enabled,
        expanded: _expanded,
      ),
      child: StudioExpander(
        header: widget.header,
        content: widget.content,
        leading: widget.leading,
        icon: widget.icon,
        trailing: widget.trailing,
        animationCurve: widget.animationCurve,
        animationDuration: widget.animationDuration,
        direction: widget.direction,
        initiallyExpanded: widget.initiallyExpanded,
        onStateChanged: (bool next) {
          setState(() => _expanded = next);
          widget.onStateChanged?.call(next);
        },
        enabled: widget.enabled,
        contentPadding: widget.contentPadding,
        radius: widget.radius,
      ),
    );
  }
}

/// Framework-agnostic structured list row adapter wrapping `StudioListTile`.
class KernelListTile extends StatelessWidget {
  const KernelListTile({
    super.key,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.tileColor,
    this.shape = kDefaultListTileShape,
    this.leading,
    this.title,
    this.subtitle,
    this.trailing,
    this.onPressed,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.cursor,
    this.contentAlignment = CrossAxisAlignment.center,
    this.contentPadding = kDefaultListTilePadding,
    this.margin = kDefaultListTileMargin,
    this.accentColor,
  })  : _isSelectable = false,
        selected = false,
        selectionMode = ListTileSelectionMode.none,
        onSelectionChange = null;

  const KernelListTile.selectable({
    super.key,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.tileColor,
    this.shape = kDefaultListTileShape,
    this.leading,
    this.title,
    this.subtitle,
    this.trailing,
    this.onPressed,
    this.focusNode,
    this.autofocus = false,
    this.selected = false,
    this.selectionMode = ListTileSelectionMode.single,
    this.onSelectionChange,
    this.semanticLabel,
    this.cursor,
    this.contentAlignment = CrossAxisAlignment.center,
    this.contentPadding = kDefaultListTilePadding,
    this.margin = kDefaultListTileMargin,
    this.accentColor,
  }) : _isSelectable = true;

  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
  final WidgetStateColor? tileColor;
  final ShapeBorder shape;
  final Widget? leading;
  final Widget? title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onPressed;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool selected;
  final ListTileSelectionMode selectionMode;
  final ValueChanged<bool>? onSelectionChange;
  final String? semanticLabel;
  final MouseCursor? cursor;
  final CrossAxisAlignment contentAlignment;
  final EdgeInsetsGeometry contentPadding;
  final EdgeInsetsGeometry margin;
  final Color? accentColor;
  final bool _isSelectable;

  @override
  Widget build(BuildContext context) {
    final effLabel = normalizeKernelText(label) ?? normalizeKernelText(semanticLabel);
    final resolvedId = resolveKernelControlId(
      id: id,
      key: key,
      label: effLabel,
      fallbackPrefix: 'kernel_list_tile',
    );
    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelListTile',
      role: KernelNodeRole.item,
      label: effLabel,
      prompt: normalizeKernelText(prompt),
      sourceRef: normalizeKernelText(sourceRef),
      bindKey: normalizeKernelText(bindKey),
      metadata: metadata,
      bindBehaviors: false,
      stateReader: () => KernelNodeStateSnapshot(
        visible: true,
        enabled: onPressed != null || onSelectionChange != null,
        selected: _isSelectable ? selected : null,
      ),
      onAction: (KernelNodeActionKind action, Object? value) {
        if (action == KernelNodeActionKind.select && _isSelectable && onSelectionChange != null) {
          onSelectionChange!(value is bool ? value : !selected);
          return true;
        }
        if (action == KernelNodeActionKind.tap && onPressed != null) {
          onPressed!();
          return true;
        }
        if (action == KernelNodeActionKind.tap && _isSelectable && onSelectionChange != null) {
          onSelectionChange!(!selected);
          return true;
        }
        return false;
      },
      child: _isSelectable
          ? StudioListTile.selectable(
              tileColor: tileColor,
              shape: shape,
              leading: leading,
              title: title,
              subtitle: subtitle,
              trailing: trailing,
              onPressed: onPressed,
              focusNode: focusNode,
              autofocus: autofocus,
              selected: selected,
              selectionMode: selectionMode,
              onSelectionChange: onSelectionChange,
              semanticLabel: semanticLabel ?? effLabel,
              cursor: cursor,
              contentAlignment: contentAlignment,
              contentPadding: contentPadding,
              margin: margin,
              accentColor: accentColor,
            )
          : StudioListTile(
              tileColor: tileColor,
              shape: shape,
              leading: leading,
              title: title,
              subtitle: subtitle,
              trailing: trailing,
              onPressed: onPressed,
              focusNode: focusNode,
              autofocus: autofocus,
              semanticLabel: semanticLabel ?? effLabel,
              cursor: cursor,
              contentAlignment: contentAlignment,
              contentPadding: contentPadding,
              margin: margin,
              accentColor: accentColor,
            ),
    );
  }
}

/// Framework-agnostic modal dialog adapter wrapping internal `StudioContentDialog`.
class KernelDialog extends StatelessWidget {
  const KernelDialog({
    super.key,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.metadata,
    this.title,
    this.content,
    this.actions,
    this.style,
    this.constraints = kDefaultContentDialogConstraints,
  });

  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final IRuntimeMetadata? metadata;
  final Widget? title;
  final Widget? content;
  final List<Widget>? actions;
  final ContentDialogThemeData? style;
  final BoxConstraints constraints;

  @override
  Widget build(BuildContext context) {
    final resolvedId = resolveKernelControlId(
      id: id,
      key: key,
      label: label,
      fallbackPrefix: 'kernel_dialog',
    );
    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelDialog',
      role: KernelNodeRole.dialog,
      label: normalizeKernelText(label),
      prompt: normalizeKernelText(prompt),
      sourceRef: normalizeKernelText(sourceRef),
      metadata: metadata,
      child: StudioContentDialog(
        title: title,
        content: content,
        actions: actions,
        style: style,
        constraints: constraints,
      ),
    );
  }
}
