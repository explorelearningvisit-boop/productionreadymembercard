import 'dart:convert';

import 'studio_models.dart';

/// Interop bridge for **Penpot (`penpot-export`)**, **W3C DTCG Design Tokens**,
/// and **Google Stitch JSON screen specs** (`designTokens` object).
class PenpotTokenBridge {
  static String _toHex(int argb) =>
      '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  static int? _parseHex(dynamic raw) {
    if (raw is int) {
      return raw <= 0xFFFFFF ? (0xFF000000 | raw) : raw;
    }
    if (raw is! String) return null;
    var s = raw.trim();
    if (s.startsWith('#')) s = s.substring(1);
    if (s.startsWith('0x') || s.startsWith('0X')) s = s.substring(2);
    if (s.length == 6) {
      final v = int.tryParse(s, radix: 16);
      return v == null ? null : (0xFF000000 | v);
    }
    if (s.length == 8) {
      final v = int.tryParse(s, radix: 16);
      if (v == null) return null;
      // Support both CSS #RRGGBBAA (no alpha-leading) and Flutter #AARRGGBB safely.
      return v;
    }
    return null;
  }

  /// Exports a [StudioDesignTheme] as W3C DTCG / `penpot-export` compatible JSON.
  static String exportToDtcgJson(StudioDesignTheme theme) {
    final map = <String, dynamic>{
      r'$schema': 'https://tr.designtokens.org/format/',
      'meta': {
        'generator': 'BAD GYM Studio',
        'themeName': theme.name,
        'styleKind': theme.styleKind.name,
      },
      'color': {
        'canvasTop': {r'$type': 'color', r'$value': _toHex(theme.canvasTop)},
        'canvasBottom': {
          r'$type': 'color',
          r'$value': _toHex(theme.canvasBottom),
        },
        'primary': {r'$type': 'color', r'$value': _toHex(theme.accentPrimary)},
        'secondary': {
          r'$type': 'color',
          r'$value': _toHex(theme.accentSecondary),
        },
        'badge': {r'$type': 'color', r'$value': _toHex(theme.accentBadge)},
        'surface': {r'$type': 'color', r'$value': _toHex(theme.cardSurfaceTop)},
        'surfaceBottom': {
          r'$type': 'color',
          r'$value': _toHex(theme.cardSurfaceBottom),
        },
        'border': {r'$type': 'color', r'$value': _toHex(theme.cardBorder)},
        if (theme.kpiColors.length >= 4) ...{
          'kpi1': {r'$type': 'color', r'$value': _toHex(theme.kpiColors[0])},
          'kpi2': {r'$type': 'color', r'$value': _toHex(theme.kpiColors[1])},
          'kpi3': {r'$type': 'color', r'$value': _toHex(theme.kpiColors[2])},
          'kpi4': {r'$type': 'color', r'$value': _toHex(theme.kpiColors[3])},
        },
      },
      'dimension': {
        'radiusDelta': {
          r'$type': 'dimension',
          r'$value': '${theme.radiusDelta.toStringAsFixed(1)}dp',
        },
        'borderWidthDelta': {
          r'$type': 'dimension',
          r'$value': '${theme.borderWidthDelta.toStringAsFixed(1)}dp',
        },
      },
      'typography': {
        'fontFamily': {
          r'$type': 'fontFamily',
          r'$value': theme.fontFamily ?? 'PlusJakartaSans',
        },
      },
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  /// Imports W3C DTCG / `penpot-export` OR Google Stitch `designTokens` JSON
  /// into a live editable [StudioDesignTheme]. Throws [FormatException] if
  /// input isn't valid JSON object.
  static StudioDesignTheme importFromJson(
    String rawJson, {
    required StudioDesignTheme baseTheme,
    String? fallbackName,
  }) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Expected a JSON object');
    }

    dynamic extractVal(dynamic node) =>
        node is Map ? (node[r'$value'] ?? node['value']) : node;

    double? parseDim(dynamic node) {
      final v = extractVal(node);
      if (v is num) return v.toDouble();
      if (v is String) {
        final cleaned = v.replaceAll(RegExp(r'[^0-9.\-]'), '');
        return double.tryParse(cleaned);
      }
      return null;
    }

    final colorObj = decoded['color'] is Map ? decoded['color'] as Map : null;
    final stitchObj = decoded['designTokens'] is Map
        ? decoded['designTokens'] as Map
        : null;
    final dimObj = decoded['dimension'] is Map
        ? decoded['dimension'] as Map
        : null;
    final typoObj = decoded['typography'] is Map
        ? decoded['typography'] as Map
        : null;
    final metaObj = decoded['meta'] is Map ? decoded['meta'] as Map : null;

    int pickColor(List<String> keys, int fallback) {
      for (final k in keys) {
        final fromColor = colorObj != null
            ? _parseHex(extractVal(colorObj[k]))
            : null;
        if (fromColor != null) return fromColor;
        final fromStitch = stitchObj != null
            ? _parseHex(extractVal(stitchObj[k]))
            : null;
        if (fromStitch != null) return fromStitch;
        final fromRoot = _parseHex(extractVal(decoded[k]));
        if (fromRoot != null) return fromRoot;
      }
      return fallback;
    }

    final canvasTop = pickColor(const [
      'canvasTop',
      'background',
      'surface',
    ], baseTheme.canvasTop);
    final canvasBottom = pickColor(const [
      'canvasBottom',
      'backgroundEnd',
      'surfaceBottom',
    ], baseTheme.canvasBottom);
    final primary = pickColor(const [
      'primary',
      'accentPrimary',
      'accent',
    ], baseTheme.accentPrimary);
    final secondary = pickColor(const [
      'secondary',
      'accentSecondary',
    ], baseTheme.accentSecondary);
    final badge = pickColor(const [
      'badge',
      'accentBadge',
    ], baseTheme.accentBadge);
    final cardTop = pickColor(const [
      'surface',
      'cardSurfaceTop',
      'card',
    ], baseTheme.cardSurfaceTop);
    final cardBot = pickColor(const [
      'surfaceBottom',
      'cardSurfaceBottom',
    ], baseTheme.cardSurfaceBottom);
    final border = pickColor(const [
      'border',
      'cardBorder',
    ], baseTheme.cardBorder);
    final kpis = <int>[
      pickColor(const ['kpi1'], baseTheme.kpiColors[0]),
      pickColor(const ['kpi2'], baseTheme.kpiColors[1]),
      pickColor(const ['kpi3'], baseTheme.kpiColors[2]),
      pickColor(const ['kpi4'], baseTheme.kpiColors[3]),
    ];

    final rawRadiusDelta = parseDim(dimObj?['radiusDelta']);
    final rawStitchRadius = parseDim(stitchObj?['radius']);
    final radiusDelta =
        rawRadiusDelta ??
        (rawStitchRadius != null
            ? (rawStitchRadius - 14.0).clamp(-4.0, 14.0)
            : baseTheme.radiusDelta);
    final borderDelta =
        parseDim(dimObj?['borderWidthDelta']) ?? baseTheme.borderWidthDelta;

    final rawFont =
        extractVal(typoObj?['fontFamily']) ??
        extractVal(stitchObj?['fontFamily']);
    final fontFamily = rawFont is String && rawFont.trim().isNotEmpty
        ? rawFont.trim()
        : baseTheme.fontFamily;

    final metaName = metaObj?['themeName'] as String?;
    final stitchTitle = decoded['project'] as String?;
    final name =
        (fallbackName ?? metaName ?? stitchTitle ?? 'Imported Token Theme')
            .trim();

    return baseTheme.copyWith(
      name: name.isEmpty ? 'Imported Token Theme' : name,
      subtitle: 'Imported · DTCG / Penpot / Stitch',
      canvasTop: canvasTop,
      canvasBottom: canvasBottom,
      accentPrimary: primary,
      accentSecondary: secondary,
      accentBadge: badge,
      cardSurfaceTop: cardTop,
      cardSurfaceBottom: cardBot,
      cardBorder: border,
      kpiColors: kpis,
      topLeftPillColors: [primary, secondary],
      radiusDelta: radiusDelta.clamp(-4.0, 14.0),
      borderWidthDelta: borderDelta.clamp(-1.0, 4.0),
      fontFamily: fontFamily,
      isCustom: true,
    );
  }
}
