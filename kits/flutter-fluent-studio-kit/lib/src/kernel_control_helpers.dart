import 'package:flutter/foundation.dart';

final RegExp _nonSlugChars = RegExp(r'[^a-z0-9_]+');
final RegExp _edgeUnderscores = RegExp(r'^_+|_+$');

/// Resolves a deterministic node ID using explicit-first precedence:
/// 1. explicit `id`
/// 2. `ValueKey<String>`
/// 3. sanitized ASCII slug derived from `label`
/// 4. `fallbackPrefix` (unique `#0`, `#1`, ... suffix assigned by `KernelRuntimeController`)
String resolveKernelControlId({
  String? id,
  Key? key,
  String? label,
  required String fallbackPrefix,
}) {
  final explicit = id?.trim();
  if (explicit != null && explicit.isNotEmpty) return explicit;

  if (key is ValueKey<String>) {
    final fromKey = key.value.trim();
    if (fromKey.isNotEmpty) return fromKey;
  }

  final rawLabel = label?.trim().toLowerCase();
  if (rawLabel != null && rawLabel.isNotEmpty) {
    final slug = rawLabel
        .replaceAll(_nonSlugChars, '_')
        .replaceAll(_edgeUnderscores, '');
    if (slug.isNotEmpty) {
      return slug.length > 32 ? slug.substring(0, 32) : slug;
    }
  }

  return fallbackPrefix;
}

/// Normalizes optional semantic text fields (`label`, `prompt`, `sourceRef`).
String? normalizeKernelText(String? raw) {
  final trimmed = raw?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  return trimmed;
}
