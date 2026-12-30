import 'dart:io';

import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import '../canva_shell/canva_theme.dart';

/// Stage P5 In-App Diagnostics & Missing-Asset Repair helper.
/// Scans registered overrides for unreadable phone-only paths and repairs them
/// safely to bundled `PulseVault` artwork without overwriting owner layouts.
class EcosystemDiagnosticsService {
  EcosystemDiagnosticsService._();

  static const String fallbackPulseVaultAsset =
      'assets/material_pack/inbox/PulseVault/top_pass_glass_asset.png';

  static Map<String, dynamic> inspectDiagnostics(
    LayoutDebugController ctrl, {
    bool checkLocalFilesExist = true,
  }) {
    final missingAssetTargets = <String>[];
    for (final id in ctrl.registeredIds) {
      final ov = ctrl.overrideFor(id);
      for (final src in [ov.imageSource, ov.bgImageSource]) {
        if (src == null || src.isEmpty) continue;
        if (src.startsWith('/') && checkLocalFilesExist) {
          if (!File(src).existsSync()) {
            missingAssetTargets.add(id);
          }
        }
      }
    }
    final sel = ctrl.selectedId;
    final selOv = sel == null ? null : ctrl.overrideFor(sel);
    final selRect = sel == null ? null : ctrl.rectFor(sel);

    return <String, dynamic>{
      'schemaVersion': 'design_ir/v2',
      'activeTheme': ctrl.effectiveDesignTheme.name,
      'selectedLayer': sel,
      if (selOv != null) 'selectedZOrder': selOv.zLayer,
      if (selOv != null)
        'selectedSourceImage': selOv.imageSource ?? selOv.bgImageSource,
      if (selRect != null)
        'selectedDimensionsDp': <String, num>{
          'w': double.parse(selRect.width.toStringAsFixed(1)),
          'h': double.parse(selRect.height.toStringAsFixed(1)),
        },
      'registeredCount': ctrl.registeredIds.length,
      'shapeCount': ctrl.shapes.length,
      'missingAssetCount': missingAssetTargets.length,
      'missingAssetTargets': missingAssetTargets,
    };
  }

  static int repairMissingAssets(
    LayoutDebugController ctrl, {
    bool checkLocalFilesExist = true,
  }) {
    var repaired = 0;
    for (final id in ctrl.registeredIds) {
      final ov = ctrl.overrideFor(id);
      var next = ov;
      var dirty = false;
      if (ov.imageSource != null &&
          ov.imageSource!.startsWith('/') &&
          (!checkLocalFilesExist || !File(ov.imageSource!).existsSync())) {
        next = next.copyWith(imageSource: fallbackPulseVaultAsset);
        dirty = true;
      }
      if (ov.bgImageSource != null &&
          ov.bgImageSource!.startsWith('/') &&
          (!checkLocalFilesExist || !File(ov.bgImageSource!).existsSync())) {
        next = next.copyWith(bgImageSource: fallbackPulseVaultAsset);
        dirty = true;
      }
      if (dirty) {
        ctrl.updateElement(id, next);
        repaired++;
      }
    }
    if (repaired > 0) ctrl.savePersisted();
    return repaired;
  }
}

class EcosystemDiagnosticsCard extends StatefulWidget {
  const EcosystemDiagnosticsCard({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<EcosystemDiagnosticsCard> createState() =>
      _EcosystemDiagnosticsCardState();
}

class _EcosystemDiagnosticsCardState extends State<EcosystemDiagnosticsCard> {
  String _repairNote = '';

  @override
  Widget build(BuildContext context) {
    final diag = EcosystemDiagnosticsService.inspectDiagnostics(widget.ctrl);
    final missing = (diag['missingAssetCount'] as num?)?.toInt() ?? 0;

    return Container(
      key: const ValueKey('ecosystem-diagnostics-card'),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: CanvaStudioTokens.surfaceSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CanvaStudioTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.health_and_safety_outlined,
                size: 13,
                color: CanvaStudioTokens.headerTeal,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Diagnostics · ${diag['activeTheme']} (${diag['schemaVersion']})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: CanvaStudioTokens.inkPrimary,
                    fontSize: 8.8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (missing > 0)
                CanvaMiniChip(
                  key: const ValueKey('diag-repair-assets-btn'),
                  label: 'Repair ($missing)',
                  active: true,
                  onTap: () {
                    final n = EcosystemDiagnosticsService.repairMissingAssets(
                      widget.ctrl,
                    );
                    setState(
                      () => _repairNote = 'Repaired $n missing asset ref(s)',
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'Layer=${diag['selectedLayer'] ?? 'None'} · Reg=${diag['registeredCount']} · Shapes=${diag['shapeCount']} · Missing=$missing${_repairNote.isNotEmpty ? ' · $_repairNote' : ''}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: CanvaStudioTokens.inkSecondary,
              fontSize: 8.0,
            ),
          ),
        ],
      ),
    );
  }
}
