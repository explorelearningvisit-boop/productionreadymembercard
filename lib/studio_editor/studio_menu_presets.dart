import 'package:flutter/material.dart';

/// Trending Menu & Vertical Rail visual presets curated from CodePen,
/// Pinterest, Blinkit, Zepto, Snapdeal, macOS Dock & Neo-Brutalist UI systems.
@immutable
class StudioMenuPreset {
  const StudioMenuPreset({
    required this.id,
    required this.name,
    required this.sourceTag,
    required this.description,
    required this.railTop,
    required this.railBottom,
    required this.railBorder,
    required this.railBorderWidth,
    required this.railRadius,
    required this.railWidth,
    required this.pillTop,
    required this.pillBottom,
    required this.pillBorder,
    required this.pillRadius,
    required this.indicatorStyle,
    required this.activeIconText,
    required this.inactiveIconText,
    required this.frostSigma,
    required this.keywords,
  });

  final String id;
  final String name;
  final String sourceTag;
  final String description;
  final int railTop;
  final int railBottom;
  final int railBorder;
  final double railBorderWidth;
  final double railRadius;
  final double railWidth;
  final int pillTop;
  final int pillBottom;
  final int pillBorder;
  final double pillRadius;

  /// One of: `capsule`, `leftBar`, `glowRim`, `floatingDot`, `notch`.
  final String indicatorStyle;
  final int activeIconText;
  final int inactiveIconText;
  final double frostSigma;
  final List<String> keywords;
}

const kStudioMenuPresets = <StudioMenuPreset>[
  StudioMenuPreset(
    id: 'blinkit_yellow',
    name: 'Blinkit Quick Yellow',
    sourceTag: 'Blinkit',
    description:
        'Warm cream rail with electric Blinkit yellow pill & bold charcoal ink',
    railTop: 0xFFFFFBEB,
    railBottom: 0xFFFEF3C7,
    railBorder: 0xFFFDE047,
    railBorderWidth: 1.5,
    railRadius: 16.0,
    railWidth: 64.0,
    pillTop: 0xFFF8CB46,
    pillBottom: 0xFFEAB308,
    pillBorder: 0xFFCA8A04,
    pillRadius: 14.0,
    indicatorStyle: 'capsule',
    activeIconText: 0xFF111827,
    inactiveIconText: 0xFF4B5563,
    frostSigma: 6.0,
    keywords: ['blinkit', 'yellow', 'quick', 'commerce', 'warm', 'pill'],
  ),
  StudioMenuPreset(
    id: 'zepto_violet',
    name: 'Zepto Violet Rush',
    sourceTag: 'Zepto',
    description:
        'Royal Zepto plum gradient with hot magenta flash bar indicator',
    railTop: 0xFF2E026D,
    railBottom: 0xFF4C1D95,
    railBorder: 0xFFA855F7,
    railBorderWidth: 1.4,
    railRadius: 18.0,
    railWidth: 64.0,
    pillTop: 0xFFFF3269,
    pillBottom: 0xFFDB2777,
    pillBorder: 0xFFF9A8D4,
    pillRadius: 12.0,
    indicatorStyle: 'leftBar',
    activeIconText: 0xFFFFFFFF,
    inactiveIconText: 0xFFE9D5FF,
    frostSigma: 12.0,
    keywords: ['zepto', 'purple', 'violet', 'pink', 'magenta', 'sidebar'],
  ),
  StudioMenuPreset(
    id: 'snapdeal_crimson',
    name: 'Snapdeal Crimson Pop',
    sourceTag: 'Snapdeal',
    description:
        'Crisp snow-slate rail with iconic Snapdeal crimson deal badge & sharp edges',
    railTop: 0xFFFFFFFF,
    railBottom: 0xFFFFF1F2,
    railBorder: 0xFFFCA5A5,
    railBorderWidth: 1.4,
    railRadius: 10.0,
    railWidth: 62.0,
    pillTop: 0xFFE40046,
    pillBottom: 0xFFBE123C,
    pillBorder: 0xFFFFE4E6,
    pillRadius: 8.0,
    indicatorStyle: 'notch',
    activeIconText: 0xFFFFFFFF,
    inactiveIconText: 0xFF334155,
    frostSigma: 0.0,
    keywords: ['snapdeal', 'red', 'crimson', 'deal', 'sharp', 'notch'],
  ),
  StudioMenuPreset(
    id: 'codepen_neon_cyan',
    name: 'CodePen Neon Cyan Pill',
    sourceTag: 'CodePen',
    description:
        'Dark obsidian frosted glass rail with glowing electric cyan rim halo',
    railTop: 0xFF0F172A,
    railBottom: 0xFF020617,
    railBorder: 0xFF00F0FF,
    railBorderWidth: 1.6,
    railRadius: 24.0,
    railWidth: 66.0,
    pillTop: 0xFF06B6D4,
    pillBottom: 0xFF2563EB,
    pillBorder: 0xFF67E8F9,
    pillRadius: 18.0,
    indicatorStyle: 'glowRim',
    activeIconText: 0xFFFFFFFF,
    inactiveIconText: 0xFF94A3B8,
    frostSigma: 16.0,
    keywords: ['codepen', 'neon', 'cyan', 'dark', 'glass', 'glow', 'cyber'],
  ),
  StudioMenuPreset(
    id: 'pinterest_pearl_frost',
    name: 'Pinterest Pearl Frost',
    sourceTag: 'Pinterest',
    description:
        'Luminous frosted crystal glass rail with sky-indigo active pill',
    railTop: 0xFFE0F2FE,
    railBottom: 0xFFEDE9FE,
    railBorder: 0xFFFFFFFF,
    railBorderWidth: 1.5,
    railRadius: 22.0,
    railWidth: 64.0,
    pillTop: 0xFF3B82F6,
    pillBottom: 0xFF6366F1,
    pillBorder: 0xFFBAE6FD,
    pillRadius: 16.0,
    indicatorStyle: 'capsule',
    activeIconText: 0xFFFFFFFF,
    inactiveIconText: 0xFF1E293B,
    frostSigma: 18.0,
    keywords: ['pinterest', 'frost', 'glass', 'pearl', 'blue', 'crystal'],
  ),
  StudioMenuPreset(
    id: 'macos_liquid_dock',
    name: 'macOS Liquid Dock',
    sourceTag: 'macOS Dock',
    description:
        'Smoked dock translucency with sky-indigo capsule & active floating dot',
    railTop: 0xFF1E293B,
    railBottom: 0xFF0F172A,
    railBorder: 0x8FFFFFFF,
    railBorderWidth: 1.2,
    railRadius: 26.0,
    railWidth: 68.0,
    pillTop: 0xFF38BDF8,
    pillBottom: 0xFF818CF8,
    pillBorder: 0xFFE0F2FE,
    pillRadius: 22.0,
    indicatorStyle: 'floatingDot',
    activeIconText: 0xFFFFFFFF,
    inactiveIconText: 0xFFE2E8F0,
    frostSigma: 16.0,
    keywords: ['macos', 'dock', 'apple', 'liquid', 'dot', 'capsule'],
  ),
  StudioMenuPreset(
    id: 'pinterest_clay_mint',
    name: 'Pinterest Clay Mint',
    sourceTag: 'Clay',
    description:
        'Pastel emerald-mint clay rail with inflated bright green pill',
    railTop: 0xFFECFDF5,
    railBottom: 0xFFD1FAE5,
    railBorder: 0xFF6EE7B7,
    railBorderWidth: 1.6,
    railRadius: 20.0,
    railWidth: 64.0,
    pillTop: 0xFF10B981,
    pillBottom: 0xFF059669,
    pillBorder: 0xFFA7F3D0,
    pillRadius: 16.0,
    indicatorStyle: 'capsule',
    activeIconText: 0xFFFFFFFF,
    inactiveIconText: 0xFF064E3B,
    frostSigma: 4.0,
    keywords: ['clay', 'mint', 'green', 'emerald', 'pinterest', 'pastel'],
  ),
  StudioMenuPreset(
    id: 'codepen_neobrutal_lime',
    name: 'CodePen Neo-Brutal Lime',
    sourceTag: 'Brutal',
    description:
        'Hyper-lime active chip with bold 2.2dp dark border & editorial pop',
    railTop: 0xFFF7FEE7,
    railBottom: 0xFFECFCCB,
    railBorder: 0xFF09090B,
    railBorderWidth: 2.2,
    railRadius: 10.0,
    railWidth: 64.0,
    pillTop: 0xFFC4F033,
    pillBottom: 0xFFA3E635,
    pillBorder: 0xFF09090B,
    pillRadius: 8.0,
    indicatorStyle: 'notch',
    activeIconText: 0xFF09090B,
    inactiveIconText: 0xFF18181B,
    frostSigma: 0.0,
    keywords: ['brutal', 'lime', 'codepen', 'bold', 'black', 'border'],
  ),
  StudioMenuPreset(
    id: 'dynamic_notch_indigo',
    name: 'Dynamic Notch Indigo',
    sourceTag: 'Pinterest',
    description:
        'Deep indigo rail with golden amber notch tab & high-contrast ink',
    railTop: 0xFF1E1B4B,
    railBottom: 0xFF312E81,
    railBorder: 0xFF818CF8,
    railBorderWidth: 1.3,
    railRadius: 18.0,
    railWidth: 64.0,
    pillTop: 0xFFFACC15,
    pillBottom: 0xFFF59E0B,
    pillBorder: 0xFFFEF08A,
    pillRadius: 14.0,
    indicatorStyle: 'notch',
    activeIconText: 0xFF1E1B4B,
    inactiveIconText: 0xFFC7D2FE,
    frostSigma: 10.0,
    keywords: ['indigo', 'gold', 'amber', 'notch', 'dynamic', 'pinterest'],
  ),
  StudioMenuPreset(
    id: 'instagram_prism_sunset',
    name: 'Instagram Prism Sunset',
    sourceTag: 'CodePen',
    description:
        'Dark velvet frost rail with coral-orange-magenta prism gradient pill',
    railTop: 0xFF1F1638,
    railBottom: 0xFF2D1230,
    railBorder: 0xFFF472B6,
    railBorderWidth: 1.4,
    railRadius: 20.0,
    railWidth: 64.0,
    pillTop: 0xFFEC4899,
    pillBottom: 0xFFF97316,
    pillBorder: 0xFFFBCFE8,
    pillRadius: 14.0,
    indicatorStyle: 'glowRim',
    activeIconText: 0xFFFFFFFF,
    inactiveIconText: 0xFFFBCFE8,
    frostSigma: 14.0,
    keywords: ['instagram', 'sunset', 'pink', 'orange', 'prism', 'codepen'],
  ),
  StudioMenuPreset(
    id: 'chalk_graphite_editorial',
    name: 'Training Chalk Graphite',
    sourceTag: 'Editorial',
    description:
        'Matte architectural graphite rail with crisp electric lime active pill',
    railTop: 0xFF18181B,
    railBottom: 0xFF27272A,
    railBorder: 0xFF3F3F46,
    railBorderWidth: 1.2,
    railRadius: 16.0,
    railWidth: 62.0,
    pillTop: 0xFFC4F033,
    pillBottom: 0xFF84CC16,
    pillBorder: 0xFFD9F99D,
    pillRadius: 12.0,
    indicatorStyle: 'leftBar',
    activeIconText: 0xFF09090B,
    inactiveIconText: 0xFFD4D4D8,
    frostSigma: 0.0,
    keywords: ['graphite', 'chalk', 'minimal', 'matte', 'dark', 'lime'],
  ),
  StudioMenuPreset(
    id: 'rose_velvet_frosted',
    name: 'Rose Velvet Frosted',
    sourceTag: 'Pinterest',
    description:
        'Plum-rose glass blur rail with coral pink glow pill & soft white border',
    railTop: 0xFF3B0764,
    railBottom: 0xFF500724,
    railBorder: 0xFFF9A8D4,
    railBorderWidth: 1.3,
    railRadius: 22.0,
    railWidth: 64.0,
    pillTop: 0xFFF43F5E,
    pillBottom: 0xFFEC4899,
    pillBorder: 0xFFFFE4E6,
    pillRadius: 16.0,
    indicatorStyle: 'floatingDot',
    activeIconText: 0xFFFFFFFF,
    inactiveIconText: 0xFFFCE7F3,
    frostSigma: 15.0,
    keywords: ['rose', 'velvet', 'pink', 'plum', 'glass', 'frost'],
  ),
];

/// Filters [kStudioMenuPresets] by free-form user search keywords.
List<StudioMenuPreset> filterMenuPresets(String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return kStudioMenuPresets;
  final tokens = q.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
  return kStudioMenuPresets.where((p) {
    final hay =
        '${p.name} ${p.sourceTag} ${p.description} ${p.keywords.join(' ')}'
            .toLowerCase();
    return tokens.every(hay.contains);
  }).toList();
}

/// Synthesizes a bespoke [StudioMenuPreset] from any typed prompt or color/brand
/// phrase (e.g. `"zepto neon gold"`, `"minimal glass border 24"`, etc.).
StudioMenuPreset synthesizeCustomMenuPreset(String rawQuery) {
  final q = rawQuery.trim().toLowerCase();
  final baseMatches = filterMenuPresets(q);
  if (baseMatches.isNotEmpty &&
      !q.contains('custom') &&
      q.split(' ').length == 1) {
    return baseMatches.first;
  }
  final isDark =
      q.contains('dark') ||
      q.contains('black') ||
      q.contains('obsidian') ||
      q.contains('neon') ||
      q.contains('cyber') ||
      q.contains('zepto');
  final isGlass =
      q.contains('glass') || q.contains('frost') || q.contains('blur');
  final pillPair =
      q.contains('gold') || q.contains('yellow') || q.contains('blinkit')
      ? const (0xFFFACC15, 0xFFF59E0B, 0xFF111827)
      : q.contains('pink') || q.contains('rose') || q.contains('zepto')
      ? const (0xFFEC4899, 0xFFF43F5E, 0xFFFFFFFF)
      : q.contains('red') || q.contains('crimson') || q.contains('snapdeal')
      ? const (0xFFE40046, 0xFFBE123C, 0xFFFFFFFF)
      : q.contains('green') || q.contains('emerald') || q.contains('lime')
      ? const (0xFF22C55E, 0xFF059669, 0xFFFFFFFF)
      : q.contains('purple') || q.contains('violet')
      ? const (0xFF8B5CF6, 0xFF6D28D9, 0xFFFFFFFF)
      : const (0xFF06B6D4, 0xFF2563EB, 0xFFFFFFFF);
  final indicator = q.contains('bar') || q.contains('side')
      ? 'leftBar'
      : q.contains('dot')
      ? 'floatingDot'
      : q.contains('notch')
      ? 'notch'
      : q.contains('glow') || q.contains('neon')
      ? 'glowRim'
      : 'capsule';
  final railTop = isDark ? 0xFF0F172A : 0xFFF8FAFC;
  final railBot = isDark ? 0xFF1E1B4B : 0xFFE2E8F0;
  return StudioMenuPreset(
    id: 'custom_${q.hashCode.abs()}',
    name: rawQuery.trim().isEmpty ? 'Custom Menu' : '${rawQuery.trim()} Menu',
    sourceTag: 'AI Mix',
    description: 'Generated live from "$rawQuery"',
    railTop: railTop,
    railBottom: railBot,
    railBorder: pillPair.$1,
    railBorderWidth: q.contains('brutal') ? 2.2 : 1.5,
    railRadius: q.contains('sharp') ? 8.0 : (isGlass ? 22.0 : 16.0),
    railWidth: 64.0,
    pillTop: pillPair.$1,
    pillBottom: pillPair.$2,
    pillBorder: pillPair.$2,
    pillRadius: q.contains('sharp') ? 8.0 : 14.0,
    indicatorStyle: indicator,
    activeIconText: pillPair.$3,
    inactiveIconText: isDark ? 0xFFE2E8F0 : 0xFF1E293B,
    frostSigma: isGlass ? 16.0 : 6.0,
    keywords: q.split(RegExp(r'\s+')),
  );
}
