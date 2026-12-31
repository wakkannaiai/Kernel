import 'package:fluent_ui/fluent_ui.dart';

import 'kernel_behaviors.dart';
import 'kernel_control_helpers.dart';
import 'kernel_flutter_adapters.dart';
import 'kernel_material.dart';
import 'kernel_metadata.dart';
import 'kernel_node_factory.dart';
import 'kernel_runtime_types.dart';
import 'studio_extras.dart';
import 'studio_feedback.dart';
import 'studio_form_inputs.dart';
import 'studio_skin.dart';
import 'studio_surfaces.dart';

/// Framework-agnostic single-line or multiline text input adapter wrapping `StudioTextBox`.
class KernelTextField extends StatefulWidget {
  const KernelTextField({
    super.key,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.controller,
    this.editable,
    this.focusNode,
    this.placeholder,
    this.placeholderStyle,
    this.style,
    this.maxLines = 1,
    this.minLines,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
    this.prefix,
    this.suffix,
    this.padding = kTextBoxPadding,
    this.highlightColor,
    this.radius = 7.0,
    this.backgroundColor,
    this.borderColor,
  });

  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
  final TextEditingController? controller;
  final ITextEditable? editable;
  final FocusNode? focusNode;
  final String? placeholder;
  final TextStyle? placeholderStyle;
  final TextStyle? style;
  final int? maxLines;
  final int? minLines;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? prefix;
  final Widget? suffix;
  final EdgeInsetsGeometry padding;
  final Color? highlightColor;
  final double radius;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  State<KernelTextField> createState() => _KernelTextFieldState();
}

class _KernelTextFieldState extends State<KernelTextField> {
  TextEditingController? _ownedController;
  FocusNode? _ownedFocusNode;

  TextEditingController get _controller {
    final ed = widget.editable;
    if (ed is FlutterTextEditable) return ed.controller;
    return widget.controller ?? (_ownedController ??= TextEditingController());
  }

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownedFocusNode ??= FocusNode());

  @override
  void dispose() {
    _ownedController?.dispose();
    _ownedFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effLabel = normalizeKernelText(widget.label) ?? normalizeKernelText(widget.placeholder);
    final resolvedId = resolveKernelControlId(
      id: widget.id,
      key: widget.key,
      label: effLabel,
      fallbackPrefix: 'kernel_text_field',
    );
    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelTextField',
      role: KernelNodeRole.input,
      label: effLabel,
      prompt: normalizeKernelText(widget.prompt),
      sourceRef: normalizeKernelText(widget.sourceRef),
      bindKey: normalizeKernelText(widget.bindKey),
      metadata: widget.metadata,
      bindBehaviors: false,
      stateReader: () => KernelNodeStateSnapshot(
        visible: true,
        enabled: widget.enabled,
        value: _controller.text,
      ),
      onAction: (KernelNodeActionKind action, Object? value) {
        if (!widget.enabled) return false;
        if (action == KernelNodeActionKind.tap) {
          if (_focusNode.canRequestFocus) _focusNode.requestFocus();
          return true;
        }
        if (action == KernelNodeActionKind.input && !widget.readOnly) {
          final next = (value ?? '').toString();
          _controller.text = next;
          final ed = widget.editable;
          if (ed != null && ed is! FlutterTextEditable) ed.input(next);
          widget.onChanged?.call(next);
          return true;
        }
        return false;
      },
      child: StudioTextBox(
        controller: _controller,
        focusNode: _focusNode,
        placeholder: widget.placeholder,
        placeholderStyle: widget.placeholderStyle,
        style: widget.style,
        maxLines: widget.maxLines,
        minLines: widget.minLines,
        enabled: widget.enabled,
        readOnly: widget.readOnly,
        autofocus: widget.autofocus,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        prefix: widget.prefix,
        suffix: widget.suffix,
        padding: widget.padding,
        highlightColor: widget.highlightColor,
        radius: widget.radius,
        backgroundColor: widget.backgroundColor,
        borderColor: widget.borderColor,
      ),
    );
  }
}

/// Framework-agnostic password field adapter wrapping `StudioPasswordBox` with masked state reporting.
class KernelPasswordField extends StatefulWidget {
  const KernelPasswordField({
    super.key,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.controller,
    this.editable,
    this.focusNode,
    this.placeholder,
    this.placeholderStyle,
    this.style,
    this.revealMode = PasswordRevealMode.peek,
    this.leadingIcon,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
    this.padding = kTextBoxPadding,
    this.highlightColor,
    this.radius = 7.0,
    this.backgroundColor,
    this.borderColor,
  });

  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
  final TextEditingController? controller;
  final ITextEditable? editable;
  final FocusNode? focusNode;
  final String? placeholder;
  final TextStyle? placeholderStyle;
  final TextStyle? style;
  final PasswordRevealMode revealMode;
  final Widget? leadingIcon;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final EdgeInsetsGeometry padding;
  final Color? highlightColor;
  final double radius;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  State<KernelPasswordField> createState() => _KernelPasswordFieldState();
}

class _KernelPasswordFieldState extends State<KernelPasswordField> {
  TextEditingController? _ownedController;

  TextEditingController get _controller {
    final ed = widget.editable;
    if (ed is FlutterTextEditable) return ed.controller;
    return widget.controller ?? (_ownedController ??= TextEditingController());
  }

  @override
  void dispose() {
    // Do NOT allocate/dispose a FocusNode for PasswordBox: fluent_ui 4.18.2+1
    // erroneously disposes non-null widget.focusNode in PasswordBox.dispose().
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effLabel = normalizeKernelText(widget.label) ?? normalizeKernelText(widget.placeholder);
    final resolvedId = resolveKernelControlId(
      id: widget.id,
      key: widget.key,
      label: effLabel,
      fallbackPrefix: 'kernel_password_field',
    );
    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelPasswordField',
      role: KernelNodeRole.input,
      label: effLabel,
      prompt: normalizeKernelText(widget.prompt),
      sourceRef: normalizeKernelText(widget.sourceRef),
      bindKey: normalizeKernelText(widget.bindKey),
      metadata: widget.metadata,
      bindBehaviors: false,
      stateReader: () => KernelNodeStateSnapshot(
        visible: true,
        enabled: widget.enabled,
        value: _controller.text.isEmpty ? '' : '*' * _controller.text.length,
      ),
      onAction: (KernelNodeActionKind action, Object? value) {
        if (!widget.enabled) return false;
        if (action == KernelNodeActionKind.tap) {
          final node = widget.focusNode;
          if (node != null && node.canRequestFocus) node.requestFocus();
          return true;
        }
        if (action == KernelNodeActionKind.input && !widget.readOnly) {
          final next = (value ?? '').toString();
          _controller.text = next;
          final ed = widget.editable;
          if (ed != null && ed is! FlutterTextEditable) ed.input(next);
          widget.onChanged?.call(next);
          return true;
        }
        return false;
      },
      child: StudioPasswordBox(
        controller: _controller,
        focusNode: widget.focusNode,
        placeholder: widget.placeholder,
        placeholderStyle: widget.placeholderStyle,
        style: widget.style,
        revealMode: widget.revealMode,
        leadingIcon: widget.leadingIcon,
        enabled: widget.enabled,
        readOnly: widget.readOnly,
        autofocus: widget.autofocus,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        padding: widget.padding,
        highlightColor: widget.highlightColor,
        radius: widget.radius,
        backgroundColor: widget.backgroundColor,
        borderColor: widget.borderColor,
      ),
    );
  }
}

/// Framework-agnostic numeric field adapter wrapping `StudioNumberBox<T>`.
class KernelNumberField<T extends num> extends StatelessWidget {
  const KernelNumberField({
    super.key,
    required this.value,
    required this.onChanged,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.onTextChange,
    this.focusNode,
    this.mode = SpinButtonPlacementMode.compact,
    this.clearButton = true,
    this.smallChange = 1,
    this.largeChange = 10,
    this.precision,
    this.min,
    this.max,
    this.allowExpressions = false,
    this.leadingIcon,
    this.autofocus = false,
    this.placeholder,
    this.placeholderStyle,
    this.style,
    this.highlightColor,
    this.radius = 7.0,
    this.backgroundColor,
    this.borderColor,
  });

  final T? value;
  final ValueChanged<T?>? onChanged;
  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
  final ValueChanged<String>? onTextChange;
  final FocusNode? focusNode;
  final SpinButtonPlacementMode mode;
  final bool clearButton;
  final num smallChange;
  final num largeChange;
  final int? precision;
  final num? min;
  final num? max;
  final bool allowExpressions;
  final Widget? leadingIcon;
  final bool autofocus;
  final String? placeholder;
  final TextStyle? placeholderStyle;
  final TextStyle? style;
  final Color? highlightColor;
  final double radius;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final effLabel = normalizeKernelText(label) ?? normalizeKernelText(placeholder);
    final resolvedId = resolveKernelControlId(
      id: id,
      key: key,
      label: effLabel,
      fallbackPrefix: 'kernel_number_field',
    );
    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelNumberField',
      role: KernelNodeRole.input,
      label: effLabel,
      prompt: normalizeKernelText(prompt),
      sourceRef: normalizeKernelText(sourceRef),
      bindKey: normalizeKernelText(bindKey),
      metadata: metadata,
      bindBehaviors: false,
      stateReader: () => KernelNodeStateSnapshot(
        visible: true,
        enabled: onChanged != null,
        value: value?.toString(),
      ),
      onAction: (KernelNodeActionKind action, Object? rawVal) {
        if (action != KernelNodeActionKind.input || onChanged == null) return false;
        final parsed = rawVal is num ? rawVal : num.tryParse(rawVal?.toString().trim() ?? '');
        if (parsed == null || !parsed.isFinite) return false;
        var clamped = parsed;
        if (min != null && clamped < min!) clamped = min!;
        if (max != null && clamped > max!) clamped = max!;
        final T typed = (T == int ? clamped.round() : clamped.toDouble()) as T;
        onChanged!(typed);
        return true;
      },
      child: StudioNumberBox<T>(
        value: value,
        onChanged: onChanged,
        onTextChange: onTextChange,
        focusNode: focusNode,
        mode: mode,
        clearButton: clearButton,
        smallChange: smallChange,
        largeChange: largeChange,
        precision: precision,
        min: min,
        max: max,
        allowExpressions: allowExpressions,
        leadingIcon: leadingIcon,
        autofocus: autofocus,
        placeholder: placeholder,
        placeholderStyle: placeholderStyle,
        style: style,
        highlightColor: highlightColor,
        radius: radius,
        backgroundColor: backgroundColor,
        borderColor: borderColor,
      ),
    );
  }
}

/// Framework-agnostic dropdown single-select adapter wrapping `StudioComboBox<T>`.
class KernelSelect<T> extends StatelessWidget {
  const KernelSelect({
    super.key,
    required this.items,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.selectedItemBuilder,
    this.value,
    this.placeholder,
    this.disabledPlaceholder,
    this.onChanged,
    this.onTap,
    this.isExpanded = false,
    this.style,
    this.focusNode,
    this.autofocus = false,
    this.popupColor,
    this.popupConstraints,
    this.radius = 7.0,
    this.backgroundColor,
    this.borderColor,
  });

  final List<ComboBoxItem<T>>? items;
  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
  final ComboBoxBuilder? selectedItemBuilder;
  final T? value;
  final Widget? placeholder;
  final Widget? disabledPlaceholder;
  final ValueChanged<T?>? onChanged;
  final VoidCallback? onTap;
  final bool isExpanded;
  final TextStyle? style;
  final FocusNode? focusNode;
  final bool autofocus;
  final Color? popupColor;
  final BoxConstraints? popupConstraints;
  final double radius;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final effLabel = normalizeKernelText(label);
    final resolvedId = resolveKernelControlId(
      id: id,
      key: key,
      label: effLabel,
      fallbackPrefix: 'kernel_select',
    );
    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelSelect',
      role: KernelNodeRole.input,
      label: effLabel,
      prompt: normalizeKernelText(prompt),
      sourceRef: normalizeKernelText(sourceRef),
      bindKey: normalizeKernelText(bindKey),
      metadata: metadata,
      bindBehaviors: false,
      stateReader: () => KernelNodeStateSnapshot(
        visible: true,
        enabled: onChanged != null,
        value: value?.toString(),
      ),
      onAction: (KernelNodeActionKind action, Object? rawVal) {
        if (action == KernelNodeActionKind.tap && onTap != null) {
          onTap!();
          return true;
        }
        if ((action == KernelNodeActionKind.select ||
                action == KernelNodeActionKind.input) &&
            onChanged != null &&
            items != null) {
          final targetStr = rawVal?.toString();
          for (final item in items!) {
            if (item.value == rawVal ||
                (targetStr != null && item.value?.toString() == targetStr)) {
              onChanged!(item.value);
              return true;
            }
          }
        }
        return false;
      },
      child: StudioComboBox<T>(
        items: items,
        selectedItemBuilder: selectedItemBuilder,
        value: value,
        placeholder: placeholder,
        disabledPlaceholder: disabledPlaceholder,
        onChanged: onChanged,
        onTap: onTap,
        isExpanded: isExpanded,
        style: style,
        focusNode: focusNode,
        autofocus: autofocus,
        popupColor: popupColor,
        popupConstraints: popupConstraints,
        radius: radius,
        backgroundColor: backgroundColor,
        borderColor: borderColor,
      ),
    );
  }
}

/// Framework-agnostic autocomplete input adapter wrapping `StudioAutoSuggestBox<T>`.
class KernelAutoSuggest<T> extends StatefulWidget {
  const KernelAutoSuggest({
    super.key,
    required this.items,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.controller,
    this.onChanged,
    this.onSelected,
    this.onOverlayVisibilityChanged,
    this.itemBuilder,
    this.noResultsFoundBuilder,
    this.sorter,
    this.leadingIcon,
    this.trailingIcon,
    this.clearButtonEnabled = true,
    this.placeholder,
    this.placeholderStyle,
    this.style,
    this.highlightColor,
    this.focusNode,
    this.autofocus = false,
    this.enableKeyboardControls = true,
    this.enabled = true,
    this.maxPopupHeight = kAutoSuggestBoxPopupMaxHeight,
    this.popupDirection = PopupDirection.below,
    this.radius = 7.0,
    this.backgroundColor,
    this.borderColor,
  });

  final List<AutoSuggestBoxItem<T>> items;
  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
  final TextEditingController? controller;
  final OnChangeAutoSuggestBox<T>? onChanged;
  final ValueChanged<AutoSuggestBoxItem<T>>? onSelected;
  final ValueChanged<bool>? onOverlayVisibilityChanged;
  final AutoSuggestBoxItemBuilder<T>? itemBuilder;
  final WidgetBuilder? noResultsFoundBuilder;
  final AutoSuggestBoxSorter<T>? sorter;
  final Widget? leadingIcon;
  final Widget? trailingIcon;
  final bool clearButtonEnabled;
  final String? placeholder;
  final TextStyle? placeholderStyle;
  final TextStyle? style;
  final Color? highlightColor;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool enableKeyboardControls;
  final bool enabled;
  final double maxPopupHeight;
  final PopupDirection popupDirection;
  final double radius;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  State<KernelAutoSuggest<T>> createState() => _KernelAutoSuggestState<T>();
}

class _KernelAutoSuggestState<T> extends State<KernelAutoSuggest<T>> {
  TextEditingController? _ownedController;

  TextEditingController get _controller =>
      widget.controller ?? (_ownedController ??= TextEditingController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effLabel = normalizeKernelText(widget.label) ?? normalizeKernelText(widget.placeholder);
    final resolvedId = resolveKernelControlId(
      id: widget.id,
      key: widget.key,
      label: effLabel,
      fallbackPrefix: 'kernel_auto_suggest',
    );
    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelAutoSuggest',
      role: KernelNodeRole.input,
      label: effLabel,
      prompt: normalizeKernelText(widget.prompt),
      sourceRef: normalizeKernelText(widget.sourceRef),
      bindKey: normalizeKernelText(widget.bindKey),
      metadata: widget.metadata,
      bindBehaviors: false,
      stateReader: () => KernelNodeStateSnapshot(
        visible: true,
        enabled: widget.enabled,
        value: _controller.text,
      ),
      onAction: (KernelNodeActionKind action, Object? rawVal) {
        if (!widget.enabled) return false;
        if (action == KernelNodeActionKind.input) {
          final next = (rawVal ?? '').toString();
          _controller.text = next;
          widget.onChanged?.call(next, TextChangedReason.userInput);
          return true;
        }
        if (action == KernelNodeActionKind.select) {
          final targetStr = rawVal?.toString();
          for (final item in widget.items) {
            if (item.value == rawVal ||
                (targetStr != null &&
                    (item.label == targetStr || item.value?.toString() == targetStr))) {
              _controller.text = item.label;
              widget.onSelected?.call(item);
              return true;
            }
          }
        }
        return false;
      },
      child: StudioAutoSuggestBox<T>(
        items: widget.items,
        controller: _controller,
        onChanged: widget.onChanged,
        onSelected: widget.onSelected,
        onOverlayVisibilityChanged: widget.onOverlayVisibilityChanged,
        itemBuilder: widget.itemBuilder,
        noResultsFoundBuilder: widget.noResultsFoundBuilder,
        sorter: widget.sorter,
        leadingIcon: widget.leadingIcon,
        trailingIcon: widget.trailingIcon,
        clearButtonEnabled: widget.clearButtonEnabled,
        placeholder: widget.placeholder,
        placeholderStyle: widget.placeholderStyle,
        style: widget.style,
        highlightColor: widget.highlightColor,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        enableKeyboardControls: widget.enableKeyboardControls,
        enabled: widget.enabled,
        maxPopupHeight: widget.maxPopupHeight,
        popupDirection: widget.popupDirection,
        radius: widget.radius,
        backgroundColor: widget.backgroundColor,
        borderColor: widget.borderColor,
      ),
    );
  }
}

/// Framework-agnostic continuous or stepped range slider adapter wrapping `StudioSlider`.
class KernelSlider extends StatelessWidget {
  const KernelSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.onChangeStart,
    this.onChangeEnd,
    this.min = 0.0,
    this.max = 100.0,
    this.divisions,
    this.style,
    this.sliderLabel,
    this.focusNode,
    this.vertical = false,
    this.autofocus = false,
    this.mouseCursor = MouseCursor.defer,
  });

  final double value;
  final ValueChanged<double>? onChanged;
  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
  final ValueChanged<double>? onChangeStart;
  final ValueChanged<double>? onChangeEnd;
  final double min;
  final double max;
  final int? divisions;
  final SliderThemeData? style;
  final String? sliderLabel;
  final FocusNode? focusNode;
  final bool vertical;
  final bool autofocus;
  final MouseCursor mouseCursor;

  @override
  Widget build(BuildContext context) {
    final effLabel = normalizeKernelText(label) ?? normalizeKernelText(sliderLabel);
    final resolvedId = resolveKernelControlId(
      id: id,
      key: key,
      label: effLabel,
      fallbackPrefix: 'kernel_slider',
    );
    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelSlider',
      role: KernelNodeRole.input,
      label: effLabel,
      prompt: normalizeKernelText(prompt),
      sourceRef: normalizeKernelText(sourceRef),
      bindKey: normalizeKernelText(bindKey),
      metadata: metadata,
      bindBehaviors: false,
      stateReader: () => KernelNodeStateSnapshot(
        visible: true,
        enabled: onChanged != null,
        value: value.toString(),
      ),
      onAction: (KernelNodeActionKind action, Object? rawVal) {
        if (action != KernelNodeActionKind.input || onChanged == null) return false;
        final parsed = rawVal is num ? rawVal.toDouble() : double.tryParse(rawVal?.toString().trim() ?? '');
        if (parsed == null || !parsed.isFinite) return false;
        onChanged!(parsed.clamp(min, max).toDouble());
        return true;
      },
      child: StudioSlider(
        value: value,
        onChanged: onChanged,
        onChangeStart: onChangeStart,
        onChangeEnd: onChangeEnd,
        min: min,
        max: max,
        divisions: divisions,
        style: style,
        label: sliderLabel,
        focusNode: focusNode,
        vertical: vertical,
        autofocus: autofocus,
        mouseCursor: mouseCursor,
      ),
    );
  }
}

/// Framework-agnostic progress bar adapter wrapping `StudioProgressBar` (`value` uses `0..100` percentage scale).
class KernelProgressBar extends StatelessWidget {
  const KernelProgressBar({
    super.key,
    this.value,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.strokeWidth = 7.0,
    this.semanticLabel,
    this.backgroundColor,
    this.activeColor,
    this.radius = 999.0,
    this.animate,
  }) : assert(value == null || (value >= 0 && value <= 100));

  final double? value;
  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
  final double strokeWidth;
  final String? semanticLabel;
  final Color? backgroundColor;
  final Color? activeColor;
  final double radius;
  final bool? animate;

  @override
  Widget build(BuildContext context) {
    final effLabel = normalizeKernelText(label) ?? normalizeKernelText(semanticLabel);
    final resolvedId = resolveKernelControlId(
      id: id,
      key: key,
      label: effLabel,
      fallbackPrefix: 'kernel_progress_bar',
    );
    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelProgressBar',
      role: KernelNodeRole.region,
      label: effLabel,
      prompt: normalizeKernelText(prompt),
      sourceRef: normalizeKernelText(sourceRef),
      bindKey: normalizeKernelText(bindKey),
      metadata: metadata,
      stateReader: () => KernelNodeStateSnapshot(
        visible: true,
        value: value != null ? '${value!.round()}%' : 'indeterminate',
      ),
      child: StudioProgressBar(
        value: value,
        strokeWidth: strokeWidth,
        semanticLabel: semanticLabel ?? effLabel,
        backgroundColor: backgroundColor,
        activeColor: activeColor,
        radius: radius,
        animate: animate,
      ),
    );
  }
}

/// Framework-agnostic status badge adapter wrapping `StudioSurfaceBadge` (lightweight isolated path by default).
class KernelBadge extends StatelessWidget {
  const KernelBadge({
    super.key,
    required this.child,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.accentColor,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 1.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    this.margin,
    this.radius = 6.0,
    this.texture,
    this.material,
    this.ignoreDefaultMaterial = true,
  });

  final Widget child;
  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
  final Color? accentColor;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final StudioSurfaceTextureSpec? texture;
  final IMaterial? material;
  final bool ignoreDefaultMaterial;

  @override
  Widget build(BuildContext context) {
    final effLabel = normalizeKernelText(label);
    final resolvedId = resolveKernelControlId(
      id: id,
      key: key,
      label: effLabel,
      fallbackPrefix: 'kernel_badge',
    );
    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelBadge',
      role: KernelNodeRole.badge,
      label: effLabel,
      prompt: normalizeKernelText(prompt),
      sourceRef: normalizeKernelText(sourceRef),
      bindKey: normalizeKernelText(bindKey),
      metadata: metadata,
      stateReader: () => KernelNodeStateSnapshot(
        visible: true,
        textPreview: effLabel,
      ),
      child: StudioSurfaceBadge(
        accentColor: accentColor,
        backgroundColor: backgroundColor,
        borderColor: borderColor,
        borderWidth: borderWidth,
        padding: padding,
        margin: margin,
        radius: radius,
        texture: texture,
        material: material,
        ignoreDefaultMaterial: ignoreDefaultMaterial,
        child: child,
      ),
    );
  }
}

/// Framework-agnostic semantic alert strip adapter wrapping `StudioInfoBar`.
class KernelAlert extends StatelessWidget {
  const KernelAlert({
    super.key,
    required this.title,
    this.id,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    this.metadata,
    this.content,
    this.action,
    this.severity = InfoBarSeverity.info,
    this.style,
    this.isLong = false,
    this.onClose,
    this.isIconVisible = true,
    this.beamHighlight,
  });

  final Widget title;
  final String? id;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final IRuntimeMetadata? metadata;
  final Widget? content;
  final Widget? action;
  final InfoBarSeverity severity;
  final InfoBarThemeData? style;
  final bool isLong;
  final VoidCallback? onClose;
  final bool isIconVisible;
  final bool? beamHighlight;

  @override
  Widget build(BuildContext context) {
    final effLabel = normalizeKernelText(label);
    final resolvedId = resolveKernelControlId(
      id: id,
      key: key,
      label: effLabel,
      fallbackPrefix: 'kernel_alert',
    );
    return buildKernelControlNode(
      id: resolvedId,
      component: 'KernelAlert',
      role: KernelNodeRole.alert,
      label: effLabel,
      prompt: normalizeKernelText(prompt),
      sourceRef: normalizeKernelText(sourceRef),
      bindKey: normalizeKernelText(bindKey),
      metadata: metadata,
      bindBehaviors: false,
      stateReader: () => KernelNodeStateSnapshot(
        visible: true,
        value: severity.name,
        textPreview: effLabel,
      ),
      onAction: (KernelNodeActionKind actionKind, Object? _) {
        if (actionKind == KernelNodeActionKind.tap && onClose != null) {
          onClose!();
          return true;
        }
        return false;
      },
      child: StudioInfoBar(
        title: title,
        content: content,
        action: action,
        severity: severity,
        style: style,
        isLong: isLong,
        onClose: onClose,
        isIconVisible: isIconVisible,
        beamHighlight: beamHighlight,
      ),
    );
  }
}
