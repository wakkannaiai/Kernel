import 'package:fluent_ui/fluent_ui.dart';

import 'kernel_control_helpers.dart';
import 'kernel_metadata.dart';
import 'kernel_node_factory.dart';
import 'kernel_runtime_types.dart';
import 'studio_buttons.dart';
import 'studio_extras.dart';
import 'studio_skin.dart';
import 'studio_toggles.dart';

/// Visual emphasis variant for `KernelButton`.
enum KernelButtonVariant {
  secondary,
  primary,
  outlined,
  icon,
}

/// Framework-agnostic button adapter wrapping `Studio*` button primitives inside a `KernelNode`.
///
/// Wires headless `Action.perform(tap)` directly to `onPressed` without attaching a
/// duplicate `GestureDetector`, guaranteeing single invocation and zero gesture contention.
class KernelButton extends StatelessWidget {
  const KernelButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.variant = KernelButtonVariant.secondary,
    this.onLongPress,
    this.onTapDown,
    this.onTapUp,
    this.focusNode,
    this.autofocus = false,
    this.style,
    this.focusable = true,
    this.radius = 7.0,
    this.baseColor,
    this.accentColor,
    this.bevelWidth = 9.0,
    this.showSurface = false,
    this.texture,
  }) : icon = null;

  const KernelButton.primary({
    super.key,
    required this.child,
    required this.onPressed,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.onLongPress,
    this.onTapDown,
    this.onTapUp,
    this.focusNode,
    this.autofocus = false,
    this.style,
    this.focusable = true,
    this.radius = 7.0,
    Color? tint,
    this.texture,
  })  : variant = KernelButtonVariant.primary,
        icon = null,
        baseColor = null,
        accentColor = tint,
        bevelWidth = 9.0,
        showSurface = false;

  const KernelButton.outlined({
    super.key,
    required this.child,
    required this.onPressed,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.onLongPress,
    this.onTapDown,
    this.onTapUp,
    this.focusNode,
    this.autofocus = false,
    this.style,
    this.focusable = true,
    this.radius = 7.0,
    this.accentColor,
    this.texture,
  })  : variant = KernelButtonVariant.outlined,
        icon = null,
        baseColor = null,
        bevelWidth = 7.5,
        showSurface = false;

  const KernelButton.icon({
    super.key,
    required Widget this.icon,
    required this.onPressed,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.onLongPress,
    this.onTapDown,
    this.onTapUp,
    this.focusNode,
    this.autofocus = false,
    this.style,
    this.focusable = true,
    this.radius = 6.0,
    this.showSurface = false,
    this.accentColor,
    this.texture,
  })  : variant = KernelButtonVariant.icon,
        child = const SizedBox.shrink(),
        baseColor = null,
        bevelWidth = 6.5;

  final Widget child;
  final Widget? icon;
  final VoidCallback? onPressed;
  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
  final KernelButtonVariant variant;
  final VoidCallback? onLongPress;
  final GestureTapDownCallback? onTapDown;
  final GestureTapUpCallback? onTapUp;
  final FocusNode? focusNode;
  final bool autofocus;
  final ButtonStyle? style;
  final bool focusable;
  final double radius;
  final Color? baseColor;
  final Color? accentColor;
  final double bevelWidth;
  final bool showSurface;
  final StudioSurfaceTextureSpec? texture;

  String get _componentName => switch (variant) {
        KernelButtonVariant.primary => 'KernelButton.primary',
        KernelButtonVariant.outlined => 'KernelButton.outlined',
        KernelButtonVariant.icon => 'KernelButton.icon',
        KernelButtonVariant.secondary => 'KernelButton',
      };

  @override
  Widget build(BuildContext context) {
    final effLabel = normalizeKernelText(label);
    final resolvedId = resolveKernelControlId(
      id: id,
      key: key,
      label: effLabel,
      fallbackPrefix: variant == KernelButtonVariant.primary
          ? 'kernel_primary_button'
          : 'kernel_button',
    );

    final Widget rendered = switch (variant) {
      KernelButtonVariant.primary => StudioFilledButton(
          onPressed: onPressed,
          onLongPress: onLongPress,
          onTapDown: onTapDown,
          onTapUp: onTapUp,
          focusNode: focusNode,
          autofocus: autofocus,
          style: style,
          focusable: focusable,
          radius: radius,
          tint: accentColor,
          texture: texture,
          child: child,
        ),
      KernelButtonVariant.outlined => StudioOutlinedButton(
          onPressed: onPressed,
          onLongPress: onLongPress,
          onTapDown: onTapDown,
          onTapUp: onTapUp,
          focusNode: focusNode,
          autofocus: autofocus,
          style: style,
          focusable: focusable,
          radius: radius,
          accentColor: accentColor,
          texture: texture,
          child: child,
        ),
      KernelButtonVariant.icon => StudioIconButton(
          icon: icon ?? child,
          onPressed: onPressed,
          onLongPress: onLongPress,
          onTapDown: onTapDown,
          onTapUp: onTapUp,
          focusNode: focusNode,
          autofocus: autofocus,
          style: style,
          focusable: focusable,
          radius: radius,
          showSurface: showSurface,
          accentColor: accentColor,
          texture: texture,
        ),
      KernelButtonVariant.secondary => StudioButton(
          onPressed: onPressed,
          onLongPress: onLongPress,
          onTapDown: onTapDown,
          onTapUp: onTapUp,
          focusNode: focusNode,
          autofocus: autofocus,
          style: style,
          focusable: focusable,
          radius: radius,
          baseColor: baseColor,
          accentColor: accentColor,
          bevelWidth: bevelWidth,
          texture: texture,
          child: child,
        ),
    };

    return buildKernelControlNode(
      id: resolvedId,
      component: _componentName,
      role: KernelNodeRole.button,
      label: effLabel,
      prompt: normalizeKernelText(prompt),
      sourceRef: normalizeKernelText(sourceRef),
      bindKey: normalizeKernelText(bindKey),
      metadata: metadata,
      bindBehaviors: false,
      stateReader: () => KernelNodeStateSnapshot(
        visible: true,
        enabled: onPressed != null,
        textPreview: effLabel,
      ),
      onAction: (KernelNodeActionKind action, Object? _) {
        if (action == KernelNodeActionKind.tap && onPressed != null) {
          onPressed!();
          return true;
        }
        return false;
      },
      child: rendered,
    );
  }
}

/// Framework-agnostic toggle pill adapter wrapping `StudioTogglePill`.
class KernelTogglePill extends StatelessWidget {
  const KernelTogglePill({
    super.key,
    required this.child,
    required this.selected,
    required this.onPressed,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.accentColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    this.radius = 6.0,
    this.texture,
  });

  final Widget child;
  final bool selected;
  final VoidCallback? onPressed;
  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
  final Color? accentColor;
  final EdgeInsetsGeometry padding;
  final double radius;
  final StudioSurfaceTextureSpec? texture;

  @override
  Widget build(BuildContext context) {
    final effLabel = normalizeKernelText(label);
    final resolvedId = resolveKernelControlId(
      id: id,
      key: key,
      label: effLabel,
      fallbackPrefix: 'kernel_toggle_pill',
    );
    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelTogglePill',
      role: KernelNodeRole.toggle,
      label: effLabel,
      prompt: normalizeKernelText(prompt),
      sourceRef: normalizeKernelText(sourceRef),
      bindKey: normalizeKernelText(bindKey),
      metadata: metadata,
      bindBehaviors: false,
      stateReader: () => KernelNodeStateSnapshot(
        visible: true,
        enabled: onPressed != null,
        selected: selected,
        checked: selected,
      ),
      onAction: (KernelNodeActionKind action, Object? _) {
        if ((action == KernelNodeActionKind.tap ||
                action == KernelNodeActionKind.toggle ||
                action == KernelNodeActionKind.select) &&
            onPressed != null) {
          onPressed!();
          return true;
        }
        return false;
      },
      child: StudioTogglePill(
        selected: selected,
        onPressed: onPressed,
        accentColor: accentColor,
        padding: padding,
        radius: radius,
        texture: texture,
        child: child,
      ),
    );
  }
}

/// Framework-agnostic toggle button adapter wrapping `StudioToggleButton`.
class KernelToggleButton extends StatelessWidget {
  const KernelToggleButton({
    super.key,
    required this.checked,
    required this.onChanged,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.child,
    this.style,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    this.radius = 7.0,
    this.accentColor,
  });

  final bool checked;
  final ValueChanged<bool>? onChanged;
  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
  final Widget? child;
  final ToggleButtonThemeData? style;
  final String? semanticLabel;
  final FocusNode? focusNode;
  final bool autofocus;
  final double radius;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final effLabel = normalizeKernelText(label) ?? normalizeKernelText(semanticLabel);
    final resolvedId = resolveKernelControlId(
      id: id,
      key: key,
      label: effLabel,
      fallbackPrefix: 'kernel_toggle_button',
    );
    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelToggleButton',
      role: KernelNodeRole.toggle,
      label: effLabel,
      prompt: normalizeKernelText(prompt),
      sourceRef: normalizeKernelText(sourceRef),
      bindKey: normalizeKernelText(bindKey),
      metadata: metadata,
      bindBehaviors: false,
      stateReader: () => KernelNodeStateSnapshot(
        visible: true,
        enabled: onChanged != null,
        checked: checked,
      ),
      onAction: (KernelNodeActionKind action, Object? value) {
        if ((action == KernelNodeActionKind.tap ||
                action == KernelNodeActionKind.toggle) &&
            onChanged != null) {
          onChanged!(value is bool ? value : !checked);
          return true;
        }
        return false;
      },
      child: StudioToggleButton(
        checked: checked,
        onChanged: onChanged,
        style: style,
        semanticLabel: semanticLabel ?? effLabel,
        focusNode: focusNode,
        autofocus: autofocus,
        radius: radius,
        accentColor: accentColor,
        child: child,
      ),
    );
  }
}

/// Framework-agnostic binary switch adapter wrapping `StudioToggleSwitch`.
class KernelSwitch extends StatelessWidget {
  const KernelSwitch({
    super.key,
    required this.checked,
    required this.onChanged,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.content,
    this.leadingContent = false,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    this.width = 50.0,
    this.height = 24.0,
  });

  final bool checked;
  final ValueChanged<bool>? onChanged;
  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
  final Widget? content;
  final bool leadingContent;
  final String? semanticLabel;
  final FocusNode? focusNode;
  final bool autofocus;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final effLabel = normalizeKernelText(label) ?? normalizeKernelText(semanticLabel);
    final resolvedId = resolveKernelControlId(
      id: id,
      key: key,
      label: effLabel,
      fallbackPrefix: 'kernel_switch',
    );
    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelSwitch',
      role: KernelNodeRole.toggle,
      label: effLabel,
      prompt: normalizeKernelText(prompt),
      sourceRef: normalizeKernelText(sourceRef),
      bindKey: normalizeKernelText(bindKey),
      metadata: metadata,
      bindBehaviors: false,
      stateReader: () => KernelNodeStateSnapshot(
        visible: true,
        enabled: onChanged != null,
        checked: checked,
      ),
      onAction: (KernelNodeActionKind action, Object? value) {
        if ((action == KernelNodeActionKind.tap ||
                action == KernelNodeActionKind.toggle) &&
            onChanged != null) {
          onChanged!(value is bool ? value : !checked);
          return true;
        }
        return false;
      },
      child: StudioToggleSwitch(
        checked: checked,
        onChanged: onChanged,
        content: content,
        leadingContent: leadingContent,
        semanticLabel: semanticLabel ?? effLabel,
        focusNode: focusNode,
        autofocus: autofocus,
        width: width,
        height: height,
      ),
    );
  }
}

/// Framework-agnostic checkbox adapter wrapping `StudioCheckbox`.
class KernelCheckbox extends StatelessWidget {
  const KernelCheckbox({
    super.key,
    required this.checked,
    required this.onChanged,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.style,
    this.content,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  final bool? checked;
  final ValueChanged<bool?>? onChanged;
  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
  final CheckboxThemeData? style;
  final Widget? content;
  final String? semanticLabel;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final effLabel = normalizeKernelText(label) ?? normalizeKernelText(semanticLabel);
    final resolvedId = resolveKernelControlId(
      id: id,
      key: key,
      label: effLabel,
      fallbackPrefix: 'kernel_checkbox',
    );
    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelCheckbox',
      role: KernelNodeRole.toggle,
      label: effLabel,
      prompt: normalizeKernelText(prompt),
      sourceRef: normalizeKernelText(sourceRef),
      bindKey: normalizeKernelText(bindKey),
      metadata: metadata,
      bindBehaviors: false,
      stateReader: () => KernelNodeStateSnapshot(
        visible: true,
        enabled: onChanged != null,
        checked: checked == true,
      ),
      onAction: (KernelNodeActionKind action, Object? value) {
        if ((action == KernelNodeActionKind.tap ||
                action == KernelNodeActionKind.toggle) &&
            onChanged != null) {
          onChanged!(value is bool ? value : (checked == true ? false : true));
          return true;
        }
        return false;
      },
      child: StudioCheckbox(
        checked: checked,
        onChanged: onChanged,
        style: style,
        content: content,
        semanticLabel: semanticLabel ?? effLabel,
        focusNode: focusNode,
        autofocus: autofocus,
      ),
    );
  }
}

/// Framework-agnostic radio button adapter wrapping `StudioRadioButton<T>`.
class KernelRadio<T> extends StatelessWidget {
  const KernelRadio({
    super.key,
    required this.value,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.style,
    this.content,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    this.enabled = true,
    this.groupRegistry,
    this.toggleable = false,
    this.onSelected,
  });

  final T value;
  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
  final RadioButtonThemeData? style;
  final Widget? content;
  final String? semanticLabel;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool enabled;
  final RadioGroupRegistry<T>? groupRegistry;
  final bool toggleable;
  final ValueChanged<T?>? onSelected;

  @override
  Widget build(BuildContext context) {
    final effLabel = normalizeKernelText(label) ?? normalizeKernelText(semanticLabel);
    final resolvedId = resolveKernelControlId(
      id: id,
      key: key,
      label: effLabel,
      fallbackPrefix: 'kernel_radio',
    );
    final registry = groupRegistry ?? RadioGroup.maybeOf<T>(context);
    final bool isSelected = registry != null && registry.groupValue == value;
    final bool effEnabled = enabled && registry != null;

    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelRadio',
      role: KernelNodeRole.toggle,
      label: effLabel,
      prompt: normalizeKernelText(prompt),
      sourceRef: normalizeKernelText(sourceRef),
      bindKey: normalizeKernelText(bindKey),
      metadata: metadata,
      bindBehaviors: false,
      stateReader: () => KernelNodeStateSnapshot(
        visible: true,
        enabled: effEnabled,
        selected: isSelected,
        checked: isSelected,
      ),
      onAction: (KernelNodeActionKind action, Object? _) {
        if ((action == KernelNodeActionKind.tap ||
                action == KernelNodeActionKind.select ||
                action == KernelNodeActionKind.toggle) &&
            effEnabled) {
          registry.onChanged(value);
          onSelected?.call(value);
          return true;
        }
        return false;
      },
      child: StudioRadioButton<T>(
        value: value,
        style: style,
        content: content,
        semanticLabel: semanticLabel ?? effLabel,
        focusNode: focusNode,
        autofocus: autofocus,
        enabled: enabled,
        groupRegistry: groupRegistry,
        toggleable: toggleable,
      ),
    );
  }
}
