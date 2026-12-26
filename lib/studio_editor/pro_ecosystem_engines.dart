import 'dart:ui' as ui;

/// Figma-style variable mode token set (Light / Dark / High-Contrast / Brand).
class ProVariableMode {
  const ProVariableMode({
    required this.id,
    required this.label,
    required this.canvasTop,
    required this.canvasBottom,
    required this.accent,
    required this.cardRadiusDelta,
    required this.frostSigma,
  });

  final String id;
  final String label;
  final int canvasTop;
  final int canvasBottom;
  final int accent;
  final double cardRadiusDelta;
  final double frostSigma;
}

/// Typed Framer-style CMS item that binds cleanly onto dashboard elements.
class ProCmsItem {
  const ProCmsItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.metricValue,
    required this.ctaLabel,
    required this.accentArgb,
  });

  final String id;
  final String title;
  final String subtitle;
  final String metricValue;
  final String ctaLabel;
  final int accentArgb;
}

/// Figma-style spatially pinned canvas comment thread.
class ProCommentPin {
  const ProCommentPin({
    required this.id,
    required this.targetId,
    required this.xFrac,
    required this.yFrac,
    required this.author,
    required this.message,
    this.resolved = false,
  });

  final String id;
  final String targetId;
  final double xFrac;
  final double yFrac;
  final String author;
  final String message;
  final bool resolved;

  ProCommentPin copyWith({bool? resolved, String? message}) => ProCommentPin(
    id: id,
    targetId: targetId,
    xFrac: xFrac,
    yFrac: yFrac,
    author: author,
    message: message ?? this.message,
    resolved: resolved ?? this.resolved,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'targetId': targetId,
    'xFrac': xFrac,
    'yFrac': yFrac,
    'author': author,
    'message': message,
    'resolved': resolved,
  };

  static ProCommentPin? fromJson(dynamic raw) {
    if (raw is! Map<String, dynamic>) return null;
    final id = raw['id']?.toString() ?? '';
    final msg = raw['message']?.toString() ?? '';
    if (id.isEmpty || msg.isEmpty) return null;
    return ProCommentPin(
      id: id,
      targetId: raw['targetId']?.toString() ?? 'Canvas',
      xFrac: (raw['xFrac'] as num?)?.toDouble() ?? 0.5,
      yFrac: (raw['yFrac'] as num?)?.toDouble() ?? 0.25,
      author: raw['author']?.toString() ?? 'Studio',
      message: msg,
      resolved: raw['resolved'] == true,
    );
  }
}

/// Spline-style interactive Trigger -> Action event rule bound to an element.
class ProEventRule {
  const ProEventRule({
    required this.targetId,
    required this.trigger,
    required this.action,
  });

  final String targetId;
  final String trigger; // 'OnTap', 'OnHover', 'OnDrag'
  final String action; // 'Bounce', 'Flip3D', 'Spin360', 'PulseGlow'

  Map<String, dynamic> toJson() => {
    'targetId': targetId,
    'trigger': trigger,
    'action': action,
  };

  static ProEventRule? fromJson(dynamic raw) {
    if (raw is! Map<String, dynamic>) return null;
    final tid = raw['targetId']?.toString() ?? '';
    if (tid.isEmpty) return null;
    return ProEventRule(
      targetId: tid,
      trigger: raw['trigger']?.toString() ?? 'OnTap',
      action: raw['action']?.toString() ?? 'Bounce',
    );
  }
}

/// Pure Flutter/Skia geometric Boolean Path engine (`Path.combine`) for Figma
/// Union / Subtract / Intersect / Exclude vector synthesis.
class ProBoolPathOps {
  ProBoolPathOps._();

  static ui.Path combineShapes({
    required ui.PathOperation operation,
    ui.Rect primary = const ui.Rect.fromLTWH(0, 0, 84, 84),
    ui.Rect secondary = const ui.Rect.fromLTWH(34, 24, 84, 84),
    double cornerRadius = 18.0,
  }) {
    final a = ui.Path()
      ..addRRect(
        ui.RRect.fromRectAndRadius(primary, ui.Radius.circular(cornerRadius)),
      );
    final b = ui.Path()..addOval(secondary);
    return ui.Path.combine(operation, a, b);
  }

  static ui.PathOperation operationFromIndex(int index) => switch (index) {
    1 => ui.PathOperation.union,
    2 => ui.PathOperation.difference,
    3 => ui.PathOperation.intersect,
    4 => ui.PathOperation.xor,
    _ => ui.PathOperation.union,
  };
}

/// Unified state container for Figma Variables/Comments, Framer CMS, Spline
/// Event Triggers, and Adobe XD Auto-Animate timings.
class ProEcosystemCatalog {
  ProEcosystemCatalog._();

  static const List<ProVariableMode> variableModes = [
    ProVariableMode(
      id: 'midnight',
      label: 'Midnight Neon',
      canvasTop: 0xFF0A0F1E,
      canvasBottom: 0xFF141E38,
      accent: 0xFFC4F033,
      cardRadiusDelta: 2.0,
      frostSigma: 14.0,
    ),
    ProVariableMode(
      id: 'pearl',
      label: 'Pearl Frost',
      canvasTop: 0xFFEAF2FF,
      canvasBottom: 0xFFF5F3FF,
      accent: 0xFF6366F1,
      cardRadiusDelta: 0.0,
      frostSigma: 16.0,
    ),
    ProVariableMode(
      id: 'emerald',
      label: 'Emerald Brand',
      canvasTop: 0xFF062E18,
      canvasBottom: 0xFF0A4D2C,
      accent: 0xFF22C55E,
      cardRadiusDelta: 1.5,
      frostSigma: 10.0,
    ),
    ProVariableMode(
      id: 'contrast',
      label: 'High Contrast',
      canvasTop: 0xFF000000,
      canvasBottom: 0xFF111827,
      accent: 0xFFFACC15,
      cardRadiusDelta: -2.0,
      frostSigma: 0.0,
    ),
  ];

  static const List<ProCmsItem> gymCmsItems = [
    ProCmsItem(
      id: 'cms_checkin',
      title: 'PRO CHECK-IN',
      subtitle: 'Biometric Face + NFC Pass',
      metricValue: '06:20 AM',
      ctaLabel: 'Instant Entry',
      accentArgb: 0xFF22C55E,
    ),
    ProCmsItem(
      id: 'cms_creatine',
      title: 'WHEY + CREATINE',
      subtitle: 'Member Flash Offer',
      metricValue: '₹499 Due',
      ctaLabel: 'Claim Deal',
      accentArgb: 0xFFFACC15,
    ),
    ProCmsItem(
      id: 'cms_pr',
      title: 'STRENGTH PR',
      subtitle: 'Bench + Deadlift Cycle',
      metricValue: '92%',
      ctaLabel: 'View Telemetry',
      accentArgb: 0xFF38BDF8,
    ),
  ];

  static const List<String> splineMatcapNames = [
    'Matte Clay',
    'Chrome Silver',
    'Obsidian Carbon',
    'Emerald Quartz',
    'Holo Prism',
  ];
}
