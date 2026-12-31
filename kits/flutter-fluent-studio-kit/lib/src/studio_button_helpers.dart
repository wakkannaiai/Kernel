import 'package:fluent_ui/fluent_ui.dart';

/// Shared transparent box decoration stripping default Fluent form borders/fills
/// so adapted controls render cleanly inside recessed [StudioWell] cavities.
const WidgetStateProperty<BoxDecoration> kTransparentInputDecoration =
    WidgetStatePropertyAll<BoxDecoration>(
  BoxDecoration(
    color: Color(0x00000000),
    border: Border.fromBorderSide(BorderSide.none),
  ),
);

/// Applies Fluent `visualDensity` padding adjustments uniformly across adapted buttons.
EdgeInsetsGeometry resolveButtonPadding(
  FluentThemeData theme,
  EdgeInsetsGeometry? resolved,
) {
  return (resolved ?? kDefaultButtonPadding)
      .add(EdgeInsetsDirectional.symmetric(
        horizontal: theme.visualDensity.horizontal,
        vertical: theme.visualDensity.vertical,
      ))
      .clamp(EdgeInsetsDirectional.zero, EdgeInsetsGeometry.infinity);
}

/// Renders centered icon + text content locked synchronously to skin palette ink.
Widget buildStudioButtonLabel({
  required BuildContext context,
  required Widget child,
  required EdgeInsetsGeometry padding,
  required Color? iconColor,
  required Color? textColor,
  required TextStyle? textStyle,
  required double? iconSize,
  FontWeight? defaultWeight,
}) {
  return Padding(
    padding: padding,
    child: IconTheme.merge(
      data: IconThemeData(color: iconColor, size: iconSize ?? 14.0),
      child: DefaultTextStyle(
        style: DefaultTextStyle.of(context).style.merge(
              (textStyle ?? const TextStyle()).copyWith(
                color: textColor,
                fontWeight: defaultWeight,
              ),
            ),
        textAlign: TextAlign.center,
        child: Center(heightFactor: 1, widthFactor: 1, child: child),
      ),
    ),
  );
}
