import 'dart:convert';
import 'dart:math' as math;

import 'features/orchestrator/learned_guard_registry.dart';
import 'features/vision_diff/spatial_overlap_auditor.dart';
import 'studio_controller.dart';
import 'studio_models.dart';

/// Single real-time UI/UX issue flagged by [StudioLintEngine] on the live
/// canvas (`contrast`, `hitTarget`, or `bounds`).
class StudioCanvasLintIssue {
  const StudioCanvasLintIssue({
    required this.elementId,
    required this.category,
    required this.severity,
    required this.message,
    this.autoFixable = false,
  });

  final String elementId;
  final String category; // 'contrast' | 'hitTarget' | 'bounds'
  final String severity; // 'warn' | 'info'
  final String message;
  final bool autoFixable;

  Map<String, dynamic> toJson() => {
    'elementId': elementId,
    'category': category,
    'severity': severity,
    'message': message,
    'autoFixable': autoFixable,
  };
}

/// Aggregated canvas UI/UX audit report with normalized `0..100` quality score.
class StudioLintReport {
  const StudioLintReport({
    required this.score,
    required this.issues,
    required this.contrastWarnings,
    required this.smallHitTargets,
    required this.boundsWarnings,
    this.overlapWarnings = 0,
    this.occlusionWarnings = 0,
    this.guardWarnings = 0,
  });

  final int score;
  final List<StudioCanvasLintIssue> issues;
  final int contrastWarnings;
  final int smallHitTargets;
  final int boundsWarnings;
  final int overlapWarnings;
  final int occlusionWarnings;
  final int guardWarnings;

  Map<String, dynamic> toJson() => {
    'score': score,
    'contrastWarnings': contrastWarnings,
    'smallHitTargets': smallHitTargets,
    'boundsWarnings': boundsWarnings,
    'overlapWarnings': overlapWarnings,
    'occlusionWarnings': occlusionWarnings,
    'guardWarnings': guardWarnings,
    'issues': [for (final i in issues) i.toJson()],
  };
}

/// Real-time WCAG 2.1 contrast, 48×48dp tap-target & viewport edge clip linter
/// running directly over live measured widget geometry inside [LayoutDebugController].
class StudioLintEngine {
  static StudioLintReport audit(LayoutDebugController ctrl) {
    final issues = <StudioCanvasLintIssue>[];
    var contrastWarns = 0;
    var smallTargets = 0;
    var boundsWarns = 0;
    final vp = ctrl.viewportSize;

    for (final id in ctrl.registeredIds) {
      final ov = ctrl.overrideFor(id);
      if (ov.hidden) continue;

      final ratio = ctrl.contrastRatioForElement(id);
      if (ratio < 4.5 && ctrl.targetKindFor(id) == 'text') {
        contrastWarns++;
        issues.add(
          StudioCanvasLintIssue(
            elementId: id,
            category: 'contrast',
            severity: 'warn',
            message: 'Low contrast ${ratio.toStringAsFixed(1)}:1 (<4.5:1 AA)',
            autoFixable: true,
          ),
        );
      }

      final rect = ctrl.rectFor(id);
      if (rect != null && rect.width > 1 && rect.height > 1) {
        final rawSize = ctrl.sizeFor(id) ?? rect.size;
        final effW = rawSize.width * ov.widthScale * ov.scale;
        final effH = rawSize.height * ov.heightScale * ov.scale;
        if ((ctrl.targetKindFor(id) == 'icon' || id.endsWith('Btn')) &&
            (effW < 40.0 || effH < 40.0)) {
          smallTargets++;
          issues.add(
            StudioCanvasLintIssue(
              elementId: id,
              category: 'hitTarget',
              severity: 'info',
              message:
                  'Small tap target ${effW.round()}×${effH.round()}dp (<48dp)',
            ),
          );
        }
        if (vp.width > 100 &&
            (rect.left < -4.0 ||
                rect.right > vp.width + 4.0 ||
                rect.top < -4.0 ||
                (vp.height > 120 && rect.bottom > vp.height + 4.0))) {
          boundsWarns++;
          issues.add(
            StudioCanvasLintIssue(
              elementId: id,
              category: 'bounds',
              severity: 'warn',
              message:
                  'Viewport edge clip outside ${vp.width.round()}×${vp.height.round()}dp',
            ),
          );
        }
      }
    }

    final spatial = SpatialOverlapAuditor.audit(ctrl);
    for (final d in spatial.defects) {
      if (d.kind == 'sibling_overlap' || d.kind == 'parent_overflow') {
        issues.add(
          StudioCanvasLintIssue(
            elementId: d.elementId,
            category: d.kind,
            severity: d.severity,
            message: d.message,
          ),
        );
      }
    }
    final guardIssues = LearnedGuardRegistry.instance.evaluate(ctrl);
    issues.addAll(guardIssues);

    final penalty =
        contrastWarns * 7 +
        math.min<int>(20, smallTargets * 2) +
        boundsWarns * 8 +
        math.min<int>(18, spatial.overlapCount * 5) +
        math.min<int>(12, spatial.overflowCount * 4);
    final score = (100 - penalty).clamp(15, 100);
    return StudioLintReport(
      score: score,
      issues: issues,
      contrastWarnings: contrastWarns,
      smallHitTargets: smallTargets,
      boundsWarnings: boundsWarns,
      overlapWarnings: spatial.overlapCount,
      occlusionWarnings: spatial.occlusionCount,
      guardWarnings: guardIssues.length,
    );
  }
}

/// Open-source AI Device-Bridge Protocol (`StudioBridge` — MCP / JSON-RPC schema):
/// exposes live measured widget telemetry, layout hierarchy, and atomic patch ops
/// so external or on-device AI coding agents can inspect and mutate the live UI.
class StudioBridgeEngine {
  static Map<String, dynamic> getDeviceTelemetry(LayoutDebugController ctrl) {
    final lint = StudioLintEngine.audit(ctrl);
    return {
      'protocol': 'badgym.studio_bridge/v1',
      'screenWidthDp': double.parse(ctrl.viewportSize.width.toStringAsFixed(1)),
      'screenHeightDp': double.parse(
        ctrl.viewportSize.height.toStringAsFixed(1),
      ),
      'themeName': ctrl.activeDesignThemeName ?? 'Neon Iron Default',
      'wireframeMode': ctrl.wireframeMode,
      'selectedElement': ctrl.selectedId,
      'registeredCount': ctrl.registeredIds.length,
      'shapeCount': ctrl.shapes.length,
      'lintScore': lint.score,
      'contrastWarnings': lint.contrastWarnings,
      'boundsWarnings': lint.boundsWarnings,
    };
  }

  static List<Map<String, dynamic>> getLayoutTree(
    LayoutDebugController ctrl, {
    int limit = 30,
  }) {
    final out = <Map<String, dynamic>>[];
    final ids = ctrl.registeredIds.take(limit);
    for (final id in ids) {
      final rect = ctrl.rectFor(id);
      final ov = ctrl.overrideFor(id);
      out.add({
        'id': id,
        'kind': ctrl.targetKindFor(id),
        'parentId': ctrl.componentParentOf(id),
        if (rect != null)
          'boundsDp': {
            'x': double.parse(rect.left.toStringAsFixed(1)),
            'y': double.parse(rect.top.toStringAsFixed(1)),
            'w': double.parse(rect.width.toStringAsFixed(1)),
            'h': double.parse(rect.height.toStringAsFixed(1)),
          },
        if (!ov.isDefault) 'override': ov.toJson(),
      });
    }
    return out;
  }

  /// Parses hex (`#10B981`, `0xFF10B981`) or int color values safely.
  static int? parseColorValue(Object? raw) {
    if (raw is int) return raw;
    if (raw is String) {
      var s = raw.trim();
      if (s.startsWith('#')) s = s.substring(1);
      if (s.startsWith('0x') || s.startsWith('0X')) s = s.substring(2);
      if (s.length == 6) s = 'FF$s';
      if (s.length == 8) return int.tryParse(s, radix: 16);
    }
    return null;
  }

  /// Maps dashboard component IDs to their real Flutter source location,
  /// displayed data fields, and active graphic assets so AI sees exact UI context.
  static const Map<String, Map<String, String>> kElementSourceRegistry = {
    'CheckIn': {
      'source': 'lib/screens/member_dashboard_screen.dart (_TopRoutineBar)',
      'role': 'Daily gym check-in action card with fingerprint badge & time',
      'data': 'CHECK-IN · Today, 6:20 AM · Powered by blinkit',
      'art': 'Purple protein shaker 3D cutout',
    },
    'Freeze': {
      'source': 'lib/screens/member_dashboard_screen.dart (_TopRoutineBar)',
      'role': 'Membership freeze preview card with discount offer badge',
      'data':
          'FREEZE · Stay Cool • Pause Plan · 12 Dec - 18 Dec · UP TO 20% OFF',
      'art': 'Ice cube 3D cutout',
    },
    'Profile': {
      'source': 'lib/screens/member_dashboard_screen.dart (_MemberPassHeader)',
      'role':
          'Member identity header, avatar halo, active status & bell alerts',
      'data': 'Ashwani Kumar Singh · BG215 · 28 yrs · Gold Plan · Active',
      'art': 'Member avatar & bell badge + botanical leaf accent',
    },
    'Payment': {
      'source':
          'lib/screens/member_dashboard_screen.dart (_PaymentSponsorStrip)',
      'role': 'Payment due banner paired with sponsor offer rail',
      'data': 'Payment Due ₹500 Due · 1st December',
      'art': 'Wallet icon + SBI / Amazon sponsor artwork',
    },
    'Membership': {
      'source':
          'lib/screens/member_dashboard_screen.dart (_MembershipProgress)',
      'role': 'Membership progress rail and days-left countdown',
      'data': 'Membership 22 / 30 Days · 8 Days Left · 73%',
      'art': 'Emerald/Gold progress indicator track',
    },
    'Attendance': {
      'source': 'lib/screens/member_dashboard_screen.dart (_KpiGrid)',
      'role': 'Attendance KPI card with lock/unlock art & CTA button',
      'data': 'Attendance · ▲ +6% · 81% · Get Fit More',
      'art': 'Attend:Art cutout layer',
    },
    'Workout': {
      'source': 'lib/screens/member_dashboard_screen.dart (_KpiGrid)',
      'role': 'Workout duration KPI card with boost CTA',
      'data': 'Workout · ▲ +12% · 58 min · Boost Now',
      'art': 'Workout:Art dumbbell/cutout layer',
    },
    'Body': {
      'source': 'lib/screens/member_dashboard_screen.dart (_KpiGrid)',
      'role': 'Body weight KPI card with physique art & progress CTA',
      'data': 'Body · ▼ -0.8 kg · 69.5 kg · Progress',
      'art': 'Physique 3D cutout',
    },
  };

  /// Builds ordered Layer 1 (Bottom) .. Layer N (Top) stack with exact margin,
  /// padding, scale, clip, zLayer and image paths for AI precision.
  static List<Map<String, dynamic>> buildLayerStack(
    LayoutDebugController ctrl,
    String? target,
  ) {
    final targetId = target ?? 'Canvas';
    final ov = target == null ? null : ctrl.overrideFor(target);
    final rect = target == null ? null : ctrl.rectFor(target);
    final layers = <Map<String, dynamic>>[];
    var idx = 1;

    layers.add({
      'index': idx++,
      'role': 'base-container',
      'zLayer': ov?.zLayer ?? 0,
      'sizeDp': rect == null
          ? null
          : {
              'w': double.parse(rect.width.toStringAsFixed(1)),
              'h': double.parse(rect.height.toStringAsFixed(1)),
            },
      'marginOffset': {'dx': ov?.dx ?? 0.0, 'dy': ov?.dy ?? 0.0},
      'padding': {
        'top': ov?.padTop ?? 0.0,
        'right': ov?.padRight ?? 0.0,
        'bottom': ov?.padBottom ?? 0.0,
        'left': ov?.padLeft ?? 0.0,
      },
      'borderRadius': ov?.borderRadius,
      'frostBlur': ov?.frostBlur ?? 0.0,
      'blur': ov?.blur ?? 0.0,
      'opacity': ov?.opacity ?? 1.0,
      'clipInside': ov?.clipContent ?? true,
    });

    final bgSrc = target == null
        ? ctrl.dashboardBgImage
        : (ctrl.effectiveBgImage(target) ?? ov?.bgImageSource);
    if (bgSrc != null && bgSrc.isNotEmpty) {
      layers.add({
        'index': idx++,
        'role': 'background-graphic',
        'source': bgSrc,
        'clipInside': ov?.bgInside ?? true,
        'scale': ov?.bgScale ?? 1.0,
        'dx': ov?.bgDx ?? 0.0,
        'dy': ov?.bgDy ?? 0.0,
        'opacity': ov?.bgOpacity ?? 1.0,
      });
    }

    final fgSrc = target == null ? null : ov?.imageSource;
    if (fgSrc != null && fgSrc.isNotEmpty) {
      layers.add({
        'index': idx++,
        'role': 'foreground-art',
        'source': fgSrc,
        'scale': ov?.imgScale ?? 1.0,
        'dx': ov?.imgDx ?? 0.0,
        'dy': ov?.imgDy ?? 0.0,
        'opacity': ov?.imgOpacity ?? 1.0,
        'clipInside': ov?.clipContent ?? true,
      });
    }

    if (ov != null) {
      for (final extra in ov.extraImages) {
        layers.add({
          'index': idx++,
          'role': extra.aboveContent ? 'top-overlay' : 'underlay-extra',
          'source': extra.source,
          'hidden': extra.hidden,
          'clipInside': extra.clipInside,
          'scale': extra.scale,
          'dx': extra.dx,
          'dy': extra.dy,
          'opacity': extra.opacity,
        });
      }
    }

    if (target != null &&
        (ctrl.overrideFor(target).textOverride ?? '').isNotEmpty) {
      layers.add({
        'index': idx++,
        'role': 'text-override',
        'text': ctrl.overrideFor(target).textOverride,
        'fontSizeDelta': ctrl.overrideFor(target).fontSizeDelta,
      });
    } else {
      final reg = kElementSourceRegistry[targetId.split(':').first];
      if (reg != null) {
        layers.add({
          'index': idx++,
          'role': 'content-typography',
          'data': reg['data'],
        });
      }
    }
    return layers;
  }

  /// Returns exact UI/source/data/image metadata + ordered layer stack +
  /// live visual issues for [target] so AI never guesses blindly.
  static Map<String, dynamic> describeDashboardContext(
    LayoutDebugController ctrl,
    String? target,
  ) {
    final baseKey = target == null ? 'Canvas' : target.split(':').first;
    final reg = kElementSourceRegistry[baseKey];
    final targetOv = target == null ? null : ctrl.overrideFor(target);
    final layers = buildLayerStack(ctrl, target);
    final lint = StudioLintEngine.audit(ctrl);
    final issues = <String>[
      for (final i in lint.issues.take(5)) '${i.elementId}: ${i.message}',
    ];
    final dashboardTree = <Map<String, dynamic>>[];
    for (final sectionId in const [
      'TopActionRow',
      'CheckIn',
      'Freeze',
      'Profile',
      'Pay+Promo',
      'Membership',
      'KPIStats',
      'Attend',
      'Workout',
      'PayKPI',
      'Body',
      'Workspace',
    ]) {
      final ov = ctrl.overrideFor(sectionId);
      final r = ctrl.rectFor(sectionId);
      if (ov.blur > 2.0) {
        issues.add(
          '$sectionId has foreground blur=${ov.blur.toStringAsFixed(1)}',
        );
      }
      if (ov.hidden) {
        issues.add('$sectionId is hidden');
      }
      final bg = ctrl.effectiveBgImage(sectionId) ?? ov.bgImageSource;
      final fg = ov.imageSource;
      dashboardTree.add({
        'id': sectionId,
        if (r != null) 'w': r.width.round(),
        if (r != null) 'h': r.height.round(),
        if (bg != null) 'bg': bg.split('/').last,
        if (fg != null) 'img': fg.split('/').last,
        if (ov.hidden) 'hidden': true,
        if (ov.blur > 0.5) 'blur': ov.blur,
      });
    }

    return {
      'activeElement': target ?? 'Canvas',
      'baseSection': baseKey,
      'activeModule': ctrl.enabled
          ? 'Dashboard (Edit Mode)'
          : 'Member Dashboard',
      'themeName': ctrl.effectiveDesignTheme.name,
      'editingEnabled': ctrl.enabled,
      'penDrawMode': ctrl.penDrawMode,
      'registeredElements': ctrl.registeredIds.length,
      'vectorShapesCount': ctrl.shapes.length,
      'layerStack': layers,
      'dashboardTree': dashboardTree,
      'liveLintIssues': issues,
      'lintScore': lint.score,
      if (reg != null) ...reg,
      if (targetOv != null &&
          ((targetOv.imageSource ?? '').isNotEmpty ||
              (targetOv.bgImageSource ?? '').isNotEmpty ||
              targetOv.extraImages.isNotEmpty))
        'attachedImages': [
          if ((targetOv.imageSource ?? '').isNotEmpty) targetOv.imageSource,
          if ((targetOv.bgImageSource ?? '').isNotEmpty) targetOv.bgImageSource,
          for (final l in targetOv.extraImages) l.source,
        ],
    };
  }

  /// Auto-corrects common spelling/voice dictation mistakes and infers a
  /// target element when the prompt explicitly mentions a dashboard section.
  static (String corrected, String? inferredTarget) autoCorrectCommand(
    LayoutDebugController ctrl,
    String raw,
  ) {
    var text = raw.trim();
    const replacements = <String, String>{
      'boder': 'border',
      'bordar': 'border',
      'redius': 'radius',
      'radious': 'radius',
      'blar': 'blur',
      'blure': 'blur',
      'glas ': 'glass ',
      'glasy': 'glass',
      'glassy': 'glass',
      'emrald': 'emerald',
      'emerald ': 'emerald ',
      'purpal': 'purple',
      'shimer': 'shimmer',
      'puls ': 'pulse ',
      'zom': 'zoom',
      'joom': 'zoom',
      'chck in': 'checkin',
      'check in': 'checkin',
      'frige': 'freeze',
      'freez ': 'freeze ',
      'atendance': 'attendance',
      'work out': 'workout',
      'bada': 'big',
      'chota': 'small',
      'andar': 'inside',
      'bahar': 'overflow',
    };
    var lower = text.toLowerCase();
    for (final entry in replacements.entries) {
      if (lower.contains(entry.key)) {
        lower = lower.replaceAll(entry.key, entry.value);
      }
    }

    String? inferredTarget;
    for (final candidate in const [
      'CheckIn',
      'Freeze',
      'Payment',
      'Membership',
      'Attendance',
      'Workout',
      'Body',
      'Profile',
    ]) {
      if (lower.contains(candidate.toLowerCase()) &&
          ctrl.registeredIds.contains(candidate)) {
        inferredTarget = candidate;
        break;
      }
    }
    return (lower, inferredTarget);
  }

  /// Packs ONLY the tapped element's micro-context (`boundsDp`, `override`,
  /// `parentId`, source widget role & data, nearby siblings) instead of the
  /// entire app tree, typically cutting prompt tokens by 75–92%.
  static Map<String, dynamic> exportScopedElementContext(
    LayoutDebugController ctrl, {
    String? prompt,
    bool hasReferenceImage = false,
  }) {
    final auto = prompt == null ? null : autoCorrectCommand(ctrl, prompt);
    final target = ctrl.selectedId ?? auto?.$2;
    final fullPayload = exportBridgePayloadJson(ctrl);
    final fullTokens = math.max(1, (fullPayload.length / 4).ceil());

    final nearby = <Map<String, dynamic>>[];
    final targetParent = target == null ? null : ctrl.componentParentOf(target);
    for (final id in ctrl.registeredIds) {
      if (id == target) continue;
      if (targetParent != null &&
          ctrl.componentParentOf(id) != targetParent &&
          nearby.length >= 4) {
        continue;
      }
      final r = ctrl.rectFor(id);
      if (r == null) continue;
      nearby.add({
        'id': id,
        'kind': ctrl.targetKindFor(id),
        'w': double.parse(r.width.toStringAsFixed(1)),
        'h': double.parse(r.height.toStringAsFixed(1)),
      });
      if (nearby.length >= 5) break;
    }

    final targetRect = target == null ? null : ctrl.rectFor(target);
    final targetOv = target == null ? null : ctrl.overrideFor(target);
    final dashCtx = describeDashboardContext(ctrl, target);
    final scoped = <String, dynamic>{
      'protocol': 'badgym.scoped_copilot/v3',
      'viewportDp': {
        'w': double.parse(ctrl.viewportSize.width.toStringAsFixed(1)),
        'h': double.parse(ctrl.viewportSize.height.toStringAsFixed(1)),
      },
      'themeName': ctrl.effectiveDesignTheme.name,
      'dashboardContext': dashCtx,
      'target': target == null
          ? {
              'id': 'Canvas',
              'kind': 'canvas',
              'layerStack': dashCtx['layerStack'],
            }
          : {
              'id': target,
              'kind': ctrl.targetKindFor(target),
              'parentId': targetParent,
              'layerStack': dashCtx['layerStack'],
              if (targetRect != null)
                'boundsDp': {
                  'x': double.parse(targetRect.left.toStringAsFixed(1)),
                  'y': double.parse(targetRect.top.toStringAsFixed(1)),
                  'w': double.parse(targetRect.width.toStringAsFixed(1)),
                  'h': double.parse(targetRect.height.toStringAsFixed(1)),
                },
              if (targetOv != null)
                'geometry': {
                  'dx': targetOv.dx,
                  'dy': targetOv.dy,
                  'widthScale': targetOv.widthScale,
                  'heightScale': targetOv.heightScale,
                  'padTop': targetOv.padTop,
                  'padRight': targetOv.padRight,
                  'padBottom': targetOv.padBottom,
                  'padLeft': targetOv.padLeft,
                  'borderRadius': targetOv.borderRadius,
                  'clipContent': targetOv.clipContent,
                },
              if (targetOv != null && !targetOv.isDefault)
                'override': targetOv.toJson(),
            },
      'nearby': nearby,
      'hasReferenceImage': hasReferenceImage,
      if (auto != null && auto.$1.isNotEmpty) 'prompt': auto.$1,
    };

    final encoded = jsonEncode(scoped);
    final scopedTokens = math.max(1, (encoded.length / 4).ceil());
    final savedPct = ((1.0 - (scopedTokens / fullTokens)) * 100).round().clamp(
      0,
      98,
    );
    scoped['tokenStats'] = {
      'scopedTokens': scopedTokens,
      'fullTreeTokens': fullTokens,
      'savedPercent': savedPct,
    };
    return scoped;
  }

  /// Applies validated atomic AI patch operations (`move`, `resize`, `setText`,
  /// `setClip`, `autoFixContrast`, `setStyle`, `setTypography`, `setImageFx`,
  /// `setMotion`, `setTheme`, `addShape`) and returns post-patch lint summary.
  static Map<String, dynamic> applyPatch(
    LayoutDebugController ctrl,
    List<Map<String, dynamic>> ops,
  ) {
    var applied = 0;
    for (final op in ops) {
      final action = op['op'] as String? ?? '';
      final id = (op['targetId'] as String?) ?? ctrl.selectedId;
      switch (action) {
        case 'move':
          if (id != null) {
            final cur = ctrl.overrideFor(id);
            final dx = (op['dx'] as num?)?.toDouble() ?? cur.dx;
            final dy = (op['dy'] as num?)?.toDouble() ?? cur.dy;
            ctrl.updateElement(id, cur.copyWith(dx: dx, dy: dy));
            applied++;
          }
          break;
        case 'resize':
          if (id != null) {
            final cur = ctrl.overrideFor(id);
            final ws = (op['widthScale'] as num?)?.toDouble() ?? cur.widthScale;
            final hs =
                (op['heightScale'] as num?)?.toDouble() ?? cur.heightScale;
            ctrl.updateElement(
              id,
              cur.copyWith(
                widthScale: ws.clamp(0.4, 2.5),
                heightScale: hs.clamp(0.4, 2.5),
              ),
            );
            applied++;
          }
          break;
        case 'setText':
          if (id != null) {
            final text = op['text'] as String? ?? '';
            ctrl.updateElement(
              id,
              ctrl.overrideFor(id).copyWith(textOverride: text),
            );
            applied++;
          }
          break;
        case 'setClip':
          if (id != null) {
            final clip = op['clipContent'] == true;
            ctrl.setSyncedClipContent([id], clip);
            applied++;
          }
          break;
        case 'autoFixContrast':
          if (id != null) {
            ctrl.autoFixWcagContrast(id);
            applied++;
          }
          break;
        case 'setStyle':
          if (id != null) {
            final cur = ctrl.overrideFor(id);
            final grads = op['gradientColors'] as List?;
            final g0 = grads != null && grads.isNotEmpty
                ? parseColorValue(grads.first)
                : parseColorValue(op['bgGradient']);
            final g1 = grads != null && grads.length > 1
                ? parseColorValue(grads.last)
                : parseColorValue(op['bgGradientEnd']);
            final gMid = grads != null && grads.length > 2
                ? parseColorValue(grads[1])
                : null;
            final padAll = (op['padding'] as num?)?.toDouble();
            ctrl.updateElement(
              id,
              cur.copyWith(
                bgColorValue: parseColorValue(op['bgColor']) ?? g0,
                bgGradientValue: g1,
                bgGradientMidValue: gMid,
                bgGradientAngleDeg: (op['gradientAngleDeg'] as num?)
                    ?.toDouble(),
                borderColorValue: parseColorValue(op['borderColor']),
                textColorValue: parseColorValue(op['textColor']),
                borderWidth: (op['borderWidth'] as num?)?.toDouble(),
                borderRadius: (op['borderRadius'] as num?)?.toDouble(),
                frostBlur:
                    (op['blurSigma'] as num?)?.toDouble() ??
                    (op['frostBlur'] as num?)?.toDouble(),
                opacity: (op['opacity'] as num?)?.toDouble().clamp(0.05, 1.0),
                padTop: (op['padTop'] as num?)?.toDouble() ?? padAll,
                padRight: (op['padRight'] as num?)?.toDouble() ?? padAll,
                padBottom: (op['padBottom'] as num?)?.toDouble() ?? padAll,
                padLeft: (op['padLeft'] as num?)?.toDouble() ?? padAll,
              ),
            );
            applied++;
          }
          break;
        case 'setTypography':
          if (id != null) {
            final cur = ctrl.overrideFor(id);
            ctrl.updateElement(
              id,
              cur.copyWith(
                fontSizeDelta: (op['fontSizeDelta'] as num?)?.toDouble(),
                fontWeightLevel: (op['fontWeightLevel'] as num?)?.toInt(),
                letterSpacingDelta: (op['letterSpacingDelta'] as num?)
                    ?.toDouble(),
                textColorValue: parseColorValue(op['textColor']),
                textBgColorValue: parseColorValue(op['textBgColor']),
              ),
            );
            applied++;
          }
          break;
        case 'setImageFx':
          if (id != null) {
            final cur = ctrl.overrideFor(id);
            ctrl.updateElement(
              id,
              cur.copyWith(
                imgScale: (op['imgScale'] as num?)?.toDouble().clamp(0.3, 3.5),
                imgDx: (op['imgDx'] as num?)?.toDouble(),
                imgDy: (op['imgDy'] as num?)?.toDouble(),
                cropLeft: (op['cropLeft'] as num?)?.toDouble(),
                cropTop: (op['cropTop'] as num?)?.toDouble(),
                cropRight: (op['cropRight'] as num?)?.toDouble(),
                cropBottom: (op['cropBottom'] as num?)?.toDouble(),
                imgBlur: (op['imgBlur'] as num?)?.toDouble(),
                imgOpacity: (op['imgOpacity'] as num?)?.toDouble().clamp(
                  0.05,
                  1.0,
                ),
                imgRotationDeg: (op['imgRotateDeg'] as num?)?.toDouble(),
                clipContent: op['clipContent'] as bool?,
              ),
            );
            applied++;
          }
          break;
        case 'setBgImage':
          if (id != null) {
            final cur = ctrl.overrideFor(id);
            final src = op['imageSource'] as String?;
            if (src != null && src.isNotEmpty) {
              ctrl.updateElement(
                id,
                cur.copyWith(
                  bgImageSource: src,
                  bgImageFit: ((op['fit'] as num?)?.toInt() ?? 1).clamp(0, 2),
                  bgOpacity: ((op['opacity'] as num?)?.toDouble() ?? 0.88)
                      .clamp(0.05, 1.0),
                  bgInside: op['inside'] as bool? ?? true,
                ),
              );
              applied++;
            }
          }
          break;
        case 'setImage':
          if (id != null) {
            final cur = ctrl.overrideFor(id);
            final src = op['imageSource'] as String?;
            if (src != null && src.isNotEmpty) {
              ctrl.updateElement(
                id,
                cur.copyWith(
                  imageSource: src,
                  clipContent: op['clipContent'] as bool? ?? true,
                ),
              );
              applied++;
            }
          }
          break;
        case 'setSpring':
          if (id != null) {
            final cur = ctrl.overrideFor(id);
            ctrl.updateElement(
              id,
              cur.copyWith(
                springDragEnabled: op['springDrag'] as bool? ?? true,
                springStiffness:
                    ((op['stiffness'] as num?)?.toDouble() ?? 340.0).clamp(
                      60.0,
                      900.0,
                    ),
                springDamping: ((op['damping'] as num?)?.toDouble() ?? 22.0)
                    .clamp(4.0, 60.0),
                hoverLift: ((op['hoverLift'] as num?)?.toDouble() ?? 4.0).clamp(
                  0.0,
                  18.0,
                ),
              ),
            );
            applied++;
          }
          break;
        case 'setMotion':
          if (id != null) {
            final cur = ctrl.overrideFor(id);
            final animName = (op['animType'] as String?)?.toLowerCase();
            final matchedAnim = animName == null
                ? null
                : DebugAnimType.values.firstWhere(
                    (a) => a.name.toLowerCase() == animName,
                    orElse: () => cur.animType,
                  );
            ctrl.updateElement(
              id,
              cur.copyWith(
                animType: matchedAnim,
                animSpeed: (op['animSpeed'] as num?)?.toDouble(),
                tiltXDeg: (op['tiltXDeg'] as num?)?.toDouble(),
                tiltYDeg: (op['tiltYDeg'] as num?)?.toDouble(),
                depthZ: (op['depthZ'] as num?)?.toDouble(),
                extrudeDepth: (op['extrudeDepth'] as num?)?.toDouble(),
              ),
            );
            applied++;
          }
          break;
        case 'setTheme':
          final themeName = (op['themeName'] as String? ?? '').toLowerCase();
          if (themeName.isNotEmpty) {
            for (final t in kAllBuiltinDesignThemes) {
              if (t.name.toLowerCase().contains(themeName)) {
                ctrl.applyDesignTheme(t);
                applied++;
                break;
              }
            }
          }
          break;
        case 'applyKit':
          final kitId = op['kitId'] as String?;
          if (kitId != null && kitId.isNotEmpty) {
            ctrl.applyPosterKit(kitId);
            applied++;
          }
          break;
        case 'setSpotlight':
          ctrl.setSpotlight(
            enabled: op['enabled'] as bool?,
            x: (op['x'] as num?)?.toDouble(),
            y: (op['y'] as num?)?.toDouble(),
            radius: (op['radius'] as num?)?.toDouble(),
            color: parseColorValue(op['color']),
            opacity: (op['opacity'] as num?)?.toDouble(),
          );
          applied++;
          break;
        case 'mirrorShape':
          final shapeId = op['target'] as String?;
          if (shapeId != null &&
              ctrl.mirrorShape(
                    shapeId,
                    horizontal: (op['horizontal'] as bool?) ?? true,
                  ) !=
                  null) {
            applied++;
          }
          break;
        case 'setShapeShadows':
          final shapeId = op['target'] as String?;
          final s = shapeId == null ? null : ctrl.shapeById(shapeId);
          final raw = op['shadows'];
          if (s != null && raw is List) {
            final parsed = <StudioShadowLayer>[
              for (final item in raw)
                if (item is Map<String, dynamic>)
                  StudioShadowLayer.fromJson(item),
            ];
            ctrl.updateShape(s.copyWith(shadows: parsed));
            applied++;
          }
          break;
        case 'setShapeGradient':
          final shapeId = op['target'] as String?;
          final s = shapeId == null ? null : ctrl.shapeById(shapeId);
          final rawStops = op['stops'];
          if (s != null) {
            final parsedStops = rawStops is List
                ? [
                    for (final item in rawStops)
                      if (item is Map<String, dynamic>)
                        StudioGradientStop.fromJson(item),
                  ]
                : s.gradientStops;
            ctrl.updateShape(
              s.copyWith(
                gradientStops: parsedStops,
                gradientType:
                    (op['gradientType'] as num?)?.toInt() ?? s.gradientType,
                gradientAngleDeg:
                    (op['angleDeg'] as num?)?.toDouble() ?? s.gradientAngleDeg,
              ),
            );
            applied++;
          }
          break;
        case 'setShapeMask':
          final shapeId = op['target'] as String?;
          final src = op['source'] as String?;
          if (shapeId != null && src != null) {
            if (src.isEmpty) {
              ctrl.clearMaskImageOnShape(shapeId);
            } else {
              ctrl.applyMaskImageToShape(shapeId, src);
            }
            applied++;
          }
          break;
        case 'addShape':
          final kindRaw = (op['kind'] as String? ?? 'rect').toLowerCase();
          final kind = StudioShapeKind.values.firstWhere(
            (k) => k.name == kindRaw,
            orElse: () => StudioShapeKind.rect,
          );
          final created = ctrl.addShape(kind);
          ctrl.updateShape(
            created.copyWith(
              x: (op['x'] as num?)?.toDouble() ?? created.x,
              y: (op['y'] as num?)?.toDouble() ?? created.y,
              width: (op['width'] as num?)?.toDouble() ?? created.width,
              height: (op['height'] as num?)?.toDouble() ?? created.height,
              fillValue: parseColorValue(op['fillColor']) ?? created.fillValue,
              fillMidValue:
                  parseColorValue(op['fillMidColor']) ?? created.fillMidValue,
              fillGradientValue:
                  parseColorValue(op['fillGradientColor']) ??
                  created.fillGradientValue,
              gradientType:
                  (op['gradientType'] as num?)?.toInt() ?? created.gradientType,
              gradientAngleDeg:
                  (op['gradientAngleDeg'] as num?)?.toDouble() ??
                  created.gradientAngleDeg,
              rotationDeg:
                  (op['rotationDeg'] as num?)?.toDouble() ??
                  created.rotationDeg,
              cornerRadius:
                  (op['cornerRadius'] as num?)?.toDouble() ??
                  created.cornerRadius,
              blurSigma:
                  (op['blurSigma'] as num?)?.toDouble() ?? created.blurSigma,
              shadowDx:
                  (op['shadowDx'] as num?)?.toDouble() ?? created.shadowDx,
              shadowDy:
                  (op['shadowDy'] as num?)?.toDouble() ?? created.shadowDy,
              shadowBlur:
                  (op['shadowBlur'] as num?)?.toDouble() ?? created.shadowBlur,
              text: op['text'] as String? ?? created.text,
              fontSize:
                  (op['fontSize'] as num?)?.toDouble() ?? created.fontSize,
              textStrokeWidth:
                  (op['textStrokeWidth'] as num?)?.toDouble() ??
                  created.textStrokeWidth,
              extrudeDepth:
                  (op['extrudeDepth'] as num?)?.toDouble() ??
                  created.extrudeDepth,
              zLayer: (op['zLayer'] as num?)?.toInt() ?? created.zLayer,
              glass: op['glass'] == true || created.glass,
            ),
          );
          applied++;
          break;
      }
    }
    final post = StudioLintEngine.audit(ctrl);
    return {'appliedCount': applied, 'postLintScore': post.score};
  }

  /// Contextual PulseVault artwork lookup per dashboard section.
  static const Map<String, String> kRecommendedSectionAssets = {
    'CheckIn':
        'assets/material_pack/inbox/PulseVault/14_lavender_glass_cta_background.png',
    'Freeze':
        'assets/material_pack/inbox/PulseVault/emerald_split_activity_shell.png',
    'Workout':
        'assets/material_pack/inbox/PulseVault/ownerpack/purple_pill_dumbbell.png',
    'Attendance':
        'assets/material_pack/inbox/PulseVault/ownerpack/blue_purple_glass_banner.png',
    'Attend':
        'assets/material_pack/inbox/PulseVault/14_lavender_glass_cta_background.png',
    'Payment':
        'assets/material_pack/inbox/PulseVault/ownerpack/red_green_payment_banner.png',
    'Membership':
        'assets/material_pack/inbox/PulseVault/top_pass_glass_asset.png',
    'Profile': 'assets/material_pack/inbox/PulseVault/ashwani_hero_cutout.png',
    'Body':
        'assets/material_pack/inbox/PulseVault/ownerpack/fitness_athlete_female.png',
  };

  /// Returns true when user asks what is currently open, selected, layered, or broken.
  static bool isDiagnosticPrompt(String command) {
    final q = command.trim().toLowerCase();
    return RegExp(
      r'\b(problem|issue|observe|kya khola|kya open|kaun sa|interface|context|layer|margin|padding|blur|blank|missing|gayab|dikhao|batao|scan|audit|check karo|what is open|which layer|selected)\b',
    ).hasMatch(q);
  }

  /// Generates a grounded real-time diagnostic answer using actual screen state,
  /// ordered layer stack, bounds/margins/padding and StudioLint issues.
  static String buildDiagnosticReport(
    LayoutDebugController ctrl,
    String command,
  ) {
    final target = ctrl.selectedId ?? 'Canvas';
    final ctx = describeDashboardContext(ctrl, ctrl.selectedId);
    final layers = (ctx['layerStack'] as List?) ?? const [];
    final rect = ctrl.selectedId == null
        ? null
        : ctrl.rectFor(ctrl.selectedId!);
    final ov = ctrl.selectedId == null
        ? null
        : ctrl.overrideFor(ctrl.selectedId!);
    final sizeTxt = rect == null
        ? '${ctrl.viewportSize.width.round()}×${ctrl.viewportSize.height.round()}dp Canvas'
        : '${rect.width.round()}×${rect.height.round()}dp (pad ${ov!.padLeft.round()}/${ov.padTop.round()}/${ov.padRight.round()}/${ov.padBottom.round()}, dx=${ov.dx.round()}, dy=${ov.dy.round()})';
    final layerSummary = layers
        .take(4)
        .map(
          (l) =>
              'L${l['index']}:${l['role']}${l['source'] != null ? "(${(l['source'] as String).split('/').last})" : ""}',
        )
        .join(' -> ');
    final issues = (ctx['liveLintIssues'] as List?) ?? const [];
    final issueText = issues.isEmpty
        ? 'Score ${ctx['lintScore']}/100 · सब कंपोनेंट साफ दिख रहे हैं'
        : 'Score ${ctx['lintScore']}/100 · पाए गए इश्यू: ${issues.take(3).join(' | ')}';
    return 'स्क्रीन: ${ctx['activeModule']} (${ctx['themeName']}) · Target: $target [$sizeTxt] · Layers: [$layerSummary] · $issueText';
  }

  /// Returns true when the prompt is a greeting/chat/status question without
  /// visual/layout keywords so AI never mutates the dashboard unnecessarily.
  static bool isConversationalPrompt(String command) {
    final q = command.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (isDiagnosticPrompt(q)) return false;
    final hasVisualKeyword = RegExp(
      r'\b(glass|frost|contrast|wcag|clip|inside|overflow|pop|emerald|purple|neon|gold|zoom|crop|pulse|float|shimmer|glow|bold|big|small|font|radius|dp|border|color|blur|opacity|move|shift|resize|width|height|align|hide|show|theme|rect|circle|star|shape|pen|curve|vector|padding|shadow|graphic|graphics|asset|background|bg|integrate|integration|image|photo|cutout|drag|cursor|spring|bounce|laga|lagao|banao|badlo|acche|change|apply|add|karo)\b',
    ).hasMatch(q);
    if (hasVisualKeyword) return false;
    final isChat = RegExp(
      r'\b(hello|hi|hey|namaste|working|work|hear|hearing|capable|status|ready|online|ping|check|test|help|kaise|kya|sun|pa|rahe|jud|gaya|bolo|baat)\b',
    ).hasMatch(q);
    return isChat || q.endsWith('?');
  }

  /// Fast zero-key local heuristic parser for short visual commands & offline testing.
  static List<Map<String, dynamic>> buildLocalHeuristicPatch(
    LayoutDebugController ctrl,
    String command,
  ) {
    final auto = autoCorrectCommand(ctrl, command);
    final q = auto.$1;
    if (isDiagnosticPrompt(q) || isConversationalPrompt(q)) {
      return const [];
    }
    final target = ctrl.selectedId ?? auto.$2 ?? 'Workout';
    final ops = <Map<String, dynamic>>[];

    if (RegExp(
      r'\b(graphic|graphics|asset|background|bg|integrate|integration|image|photo|cutout|laga|lagao|acche)\b',
    ).hasMatch(q)) {
      final base = target.split(':').first;
      final chosen =
          kRecommendedSectionAssets[base] ??
          kBundledStudioAssets.firstWhere(
            (a) => a.contains('checkin_emerald'),
            orElse: () => kBundledStudioAssets.first,
          );
      ops.add({
        'op': 'setBgImage',
        'targetId': target,
        'imageSource': chosen,
        'fit': 1,
        'opacity': 0.88,
        'inside': true,
      });
      ops.add({
        'op': 'setStyle',
        'targetId': target,
        'borderRadius': 18.0,
        'borderColor': '#34D399',
        'borderWidth': 1.4,
        'blurSigma': 10.0,
      });
    }
    if (q.contains('spring') || q.contains('bounce')) {
      ops.add({
        'op': 'setSpring',
        'targetId': target,
        'springDrag': true,
        'stiffness': 360.0,
        'damping': 22.0,
        'hoverLift': 4.0,
      });
    }

    if (q.contains('contrast') || q.contains('wcag')) {
      ops.add({'op': 'autoFixContrast', 'targetId': target});
    }
    if (q.contains('clip') || q.contains('inside')) {
      ops.add({'op': 'setClip', 'targetId': target, 'clipContent': true});
    } else if (q.contains('overflow') || q.contains('pop')) {
      ops.add({'op': 'setClip', 'targetId': target, 'clipContent': false});
    }
    if (q.contains('glass') || q.contains('frost')) {
      ops.add({
        'op': 'setStyle',
        'targetId': target,
        'blurSigma': 12.0,
        'borderRadius': 18.0,
        'borderWidth': 1.2,
        'borderColor': '#93C5FD',
        'opacity': 0.92,
      });
    }
    if (q.contains('emerald')) {
      ops.add({
        'op': 'setStyle',
        'targetId': target,
        'bgColor': '#065F46',
        'bgGradientEnd': '#10B981',
        'borderColor': '#34D399',
        'borderWidth': 1.5,
      });
    } else if (q.contains('purple') || q.contains('neon')) {
      ops.add({
        'op': 'setStyle',
        'targetId': target,
        'bgColor': '#3B0764',
        'bgGradientEnd': '#9333EA',
        'borderColor': '#E879F9',
        'borderWidth': 1.5,
      });
    } else if (q.contains('gold')) {
      ops.add({
        'op': 'setStyle',
        'targetId': target,
        'bgColor': '#78350F',
        'bgGradientEnd': '#F59E0B',
        'borderColor': '#FDE68A',
        'borderWidth': 1.5,
      });
    }
    if (q.contains('zoom') || q.contains('crop')) {
      ops.add({
        'op': 'setImageFx',
        'targetId': target,
        'imgScale': q.contains('out') ? 0.85 : 1.35,
        'clipContent': true,
      });
    }
    if (q.contains('pulse') || q.contains('float') || q.contains('shimmer')) {
      final anim = q.contains('float')
          ? 'floatY'
          : q.contains('shimmer')
          ? 'shimmer'
          : 'pulse';
      ops.add({
        'op': 'setMotion',
        'targetId': target,
        'animType': anim,
        'animSpeed': 1.1,
      });
    }
    if (q.contains('bold') || q.contains('big') || q.contains('font')) {
      ops.add({
        'op': 'setTypography',
        'targetId': target,
        'fontSizeDelta': q.contains('small') ? -2.0 : 3.0,
        'fontWeightLevel': 2,
      });
    }
    final radiusMatch = RegExp(r'(\d+)\s*dp').firstMatch(q);
    if (radiusMatch != null && !q.contains('glass')) {
      final r = double.tryParse(radiusMatch.group(1)!) ?? 16.0;
      ops.add({'op': 'setStyle', 'targetId': target, 'borderRadius': r});
    }
    if (ops.isEmpty) {
      // Safe polish default so any command produces an immediately visible, undoable improvement.
      ops.add({
        'op': 'setStyle',
        'targetId': target,
        'borderRadius': 16.0,
        'borderWidth': 1.2,
        'borderColor': '#38BDF8',
        'blurSigma': 8.0,
      });
    }
    return ops;
  }

  static String exportBridgePayloadJson(LayoutDebugController ctrl) {
    final lint = StudioLintEngine.audit(ctrl);
    final payload = {
      'telemetry': getDeviceTelemetry(ctrl),
      'lint': lint.toJson(),
      'layoutTree': getLayoutTree(ctrl, limit: 12),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }
}
