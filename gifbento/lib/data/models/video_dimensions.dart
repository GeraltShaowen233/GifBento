typedef VideoDimensions = ({int width, int height});

/// Resolves the dimensions users see after the video's display transform.
///
/// Phone cameras commonly store portrait video as landscape pixels plus a
/// rotation matrix. FFprobe output differs between containers and versions,
/// so rotation tags, side data and the display aspect ratio are all checked.
VideoDimensions resolveDisplayDimensions({
  required int encodedWidth,
  required int encodedHeight,
  Map<dynamic, dynamic>? properties,
  String? displayAspectRatio,
}) {
  final rotation = _findRotation(properties);
  if (rotation != null && rotation.abs().round() % 180 == 90) {
    return (width: encodedHeight, height: encodedWidth);
  }

  final displayRatio = _parseRatio(displayAspectRatio);
  if (displayRatio != null) {
    final encodedIsPortrait = encodedWidth < encodedHeight;
    final displayIsPortrait = displayRatio < 1;
    if (encodedIsPortrait != displayIsPortrait) {
      return (width: encodedHeight, height: encodedWidth);
    }
  }

  return (width: encodedWidth, height: encodedHeight);
}

double? _findRotation(Object? value, [String? parentKey]) {
  if (value is Map) {
    for (final entry in value.entries) {
      final key = entry.key.toString().toLowerCase();
      if (key == 'rotation' || key == 'rotate') {
        final parsed = _parseNumber(entry.value);
        if (parsed != null) return parsed;
      }
      final nested = _findRotation(entry.value, key);
      if (nested != null) return nested;
    }
  } else if (value is Iterable) {
    for (final item in value) {
      final nested = _findRotation(item, parentKey);
      if (nested != null) return nested;
    }
  } else if (value is String &&
      (parentKey == 'displaymatrix' || value.toLowerCase().contains('rotation'))) {
    final match = RegExp(
      r'rotation(?:\s+of)?\s*:?\s*(-?\d+(?:\.\d+)?)',
      caseSensitive: false,
    ).firstMatch(value);
    if (match != null) return double.tryParse(match.group(1)!);
  }
  return null;
}

double? _parseNumber(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

double? _parseRatio(String? value) {
  if (value == null) return null;
  final parts = value.split(RegExp('[:/]'));
  if (parts.length != 2) return null;
  final width = double.tryParse(parts.first);
  final height = double.tryParse(parts.last);
  if (width == null || height == null || width <= 0 || height <= 0) return null;
  return width / height;
}
