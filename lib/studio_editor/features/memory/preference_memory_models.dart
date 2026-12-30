/// Twelve personal design preference categories (Living AI Ecosystem Part 4).
enum DesignPreferenceCategory {
  visual,
  typography,
  colour,
  layout,
  borderRadius,
  glassMaterial,
  animation,
  approvedReference,
  rejectedPattern,
  successfulImpl,
  failedImpl,
  voiceFeedback,
}

extension DesignPreferenceCategoryMeta on DesignPreferenceCategory {
  String get label => switch (this) {
    DesignPreferenceCategory.visual => 'Visual',
    DesignPreferenceCategory.typography => 'Typography',
    DesignPreferenceCategory.colour => 'Colour',
    DesignPreferenceCategory.layout => 'Layout',
    DesignPreferenceCategory.borderRadius => 'Border & Radius',
    DesignPreferenceCategory.glassMaterial => 'Glass & Material',
    DesignPreferenceCategory.animation => 'Animation',
    DesignPreferenceCategory.approvedReference => 'Approved Ref',
    DesignPreferenceCategory.rejectedPattern => 'Rejected Pattern',
    DesignPreferenceCategory.successfulImpl => 'Successful Impl',
    DesignPreferenceCategory.failedImpl => 'Failed Impl',
    DesignPreferenceCategory.voiceFeedback => 'Voice Feedback',
  };
}

/// Persisted preference or evidence record backed by explicit confidence and provenance.
class DesignPreferenceRecord {
  DesignPreferenceRecord({
    required this.id,
    required this.category,
    required this.prefKey,
    required this.valueSummary,
    required this.confidence,
    required this.evidenceRef,
    required this.source,
    this.evidenceCount = 1,
    int? updatedAtMs,
    this.correctedByOwner = false,
  }) : updatedAtMs = updatedAtMs ?? DateTime.now().millisecondsSinceEpoch;

  final String id;
  final DesignPreferenceCategory category;
  final String prefKey;
  String valueSummary;
  double confidence; // 0.0 .. 1.0
  String evidenceRef;
  String source;
  int evidenceCount;
  int updatedAtMs;
  bool correctedByOwner;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'category': category.name,
    'prefKey': prefKey,
    'valueSummary': valueSummary,
    'confidence': double.parse(confidence.clamp(0.0, 1.0).toStringAsFixed(2)),
    'evidenceRef': evidenceRef,
    'source': source,
    'evidenceCount': evidenceCount,
    'updatedAtMs': updatedAtMs,
    'correctedByOwner': correctedByOwner,
  };

  factory DesignPreferenceRecord.fromJson(Map<String, dynamic> json) {
    final catName = (json['category'] ?? 'visual').toString();
    final cat = DesignPreferenceCategory.values.firstWhere(
      (c) => c.name == catName,
      orElse: () => DesignPreferenceCategory.visual,
    );
    return DesignPreferenceRecord(
      id: (json['id'] ?? '').toString(),
      category: cat,
      prefKey: (json['prefKey'] ?? '').toString(),
      valueSummary: (json['valueSummary'] ?? '').toString(),
      confidence: ((json['confidence'] as num?)?.toDouble() ?? 0.5).clamp(
        0.0,
        1.0,
      ),
      evidenceRef: (json['evidenceRef'] ?? '').toString(),
      source: (json['source'] ?? 'manual').toString(),
      evidenceCount: (json['evidenceCount'] as num?)?.toInt() ?? 1,
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt(),
      correctedByOwner: json['correctedByOwner'] == true,
    );
  }
}
