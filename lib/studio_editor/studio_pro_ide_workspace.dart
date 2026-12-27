import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../services/fleet_sync_service.dart';
import 'pro_ecosystem_engines.dart';
import 'pro_studio_engines.dart';
import 'reference_ui_decoder.dart';
import 'studio_canva_export_sheet.dart';
import 'studio_codegen.dart';
import 'studio_controller.dart';
import 'studio_motion_mesh_panel.dart';
import 'studio_open_directory.dart';
import 'studio_vector_path_studio.dart';

/// Full-Screen 6-Workbench Pro Design Studio IDE unifying:
/// 0. **Figma Pro** (Layers, Constraints Pins, Auto-Layout Padding, Variables, Skia `Path.combine` Booleans, Comments, Dev Mode Code)
/// 1. **Framer + Motion** (Interactive Spring Physics Sandbox, Curve Plot, Editable CMS Spreadsheet, Breakpoint Cascade)
/// 2. **Spline 3D GPU** (Real GLSL Fragment Shader MatCap/Fresnel/Fog + 360deg Touch Orbit + Linear/Radial Cloner + Event Node Graph)
/// 3. **Adobe XD Flow** (Interactive Bezier Artboard Flow Graph, Synced Repeat Grid, Auto-Animate Timing)
/// 4. **Canva + Fonts + Pinterest** (28 Bundled + 24 Dynamic Google Fonts, 8 Text FX, Live `fl_chart`, 420->360dp Reference Decoder)
/// 5. **AI Architect + GitHub OSS** (Prompt-to-Dashboard Generator & Full OSS Packages Directory)
class StudioProIdeWorkspace extends StatefulWidget {
  const StudioProIdeWorkspace({
    required this.ctrl,
    this.initialWorkbench = 0,
    super.key,
  });

  final LayoutDebugController ctrl;
  final int initialWorkbench;

  static Future<void> show(
    BuildContext context,
    LayoutDebugController ctrl, {
    int initialWorkbench = 0,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (_) =>
          StudioProIdeWorkspace(ctrl: ctrl, initialWorkbench: initialWorkbench),
    );
  }

  @override
  State<StudioProIdeWorkspace> createState() => _StudioProIdeWorkspaceState();
}

class _StudioProIdeWorkspaceState extends State<StudioProIdeWorkspace>
    with SingleTickerProviderStateMixin {
  late int _workbench = widget.initialWorkbench.clamp(0, 5);

  // Figma IDE local state
  String _figmaMode = 'Design'; // Design, Prototype, Dev
  int _boolOpIndex = 1; // 1..4
  late final TextEditingController _commentCtrl = TextEditingController();

  // Framer IDE local state
  double _springStiffness = 280;
  double _springDamping = 18;
  double _springMass = 1.0;
  Offset _springCardOffset = Offset.zero;
  late final AnimationController _springAnimCtrl =
      AnimationController.unbounded(vsync: this)..addListener(_onSpringTick);
  late final TextEditingController _cmsTitleCtrl = TextEditingController();
  late final TextEditingController _cmsValCtrl = TextEditingController();

  // Spline 3D GPU local state
  double _splinePitch = 0.35;
  double _splineYaw = -0.55;
  int _splineShape = 1; // 0=Sphere, 1=Torus, 2=RoundedBox
  int _splineMatcap = 3; // 0..4
  double _splineFresnel = 0.78;
  double _splineFog = 0.35;
  int _clonerCount = 5;
  ui.FragmentProgram? _splineShaderProg;

  // Adobe XD Repeat Grid & Flow state
  int _gridCols = 2;
  int _gridRows = 2;
  double _gridGap = 8.0;

  // Canva Fonts + Pinterest state
  String _fontQuery = '';
  String _fontCat = 'All';

  // AI Architect state
  late final TextEditingController _aiPromptCtrl = TextEditingController();

  static const _workbenches = <({String label, IconData icon, Color accent})>[
    (
      label: 'Figma IDE',
      icon: Icons.design_services_rounded,
      accent: Color(0xFF38BDF8),
    ),
    (
      label: 'Framer Motion',
      icon: Icons.bolt_rounded,
      accent: Color(0xFFA855F7),
    ),
    (
      label: 'Spline 3D GPU',
      icon: Icons.view_in_ar_rounded,
      accent: Color(0xFF22C55E),
    ),
    (
      label: 'Adobe XD',
      icon: Icons.account_tree_rounded,
      accent: Color(0xFFEC4899),
    ),
    (
      label: 'Canva & Fonts',
      icon: Icons.font_download_rounded,
      accent: Color(0xFFF59E0B),
    ),
    (
      label: 'AI & GitHub',
      icon: Icons.auto_awesome_rounded,
      accent: Color(0xFF6366F1),
    ),
  ];

  static const _fontCatalog = <({String id, String label, String cat})>[
    (id: 'PlusJakartaSans', label: 'Plus Jakarta', cat: 'Sans'),
    (id: 'Outfit', label: 'Outfit', cat: 'Sans'),
    (id: 'Sora', label: 'Sora', cat: 'Futuristic'),
    (id: 'SpaceGrotesk', label: 'Space Grotesk', cat: 'Futuristic'),
    (id: 'Poppins', label: 'Poppins', cat: 'Sans'),
    (id: 'Montserrat', label: 'Montserrat', cat: 'Sans'),
    (id: 'DMSans', label: 'DM Sans', cat: 'Sans'),
    (id: 'BebasNeue', label: 'Bebas Neue', cat: 'Display'),
    (id: 'Oswald', label: 'Oswald', cat: 'Display'),
    (id: 'Bangers', label: 'Bangers', cat: 'Display'),
    (id: 'Righteous', label: 'Righteous', cat: 'Futuristic'),
    (id: 'CinzelDecorative', label: 'Cinzel Royal', cat: 'Serif'),
    (id: 'PlayfairDisplay', label: 'Playfair Serif', cat: 'Serif'),
    (id: 'MouseMemoirs', label: 'Mouse Memoirs', cat: 'Script'),
    (id: 'Pacifico', label: 'Pacifico', cat: 'Script'),
    (id: 'gf:Orbitron', label: 'Orbitron (GF Live)', cat: 'Futuristic'),
    (id: 'gf:Syne', label: 'Syne (GF Live)', cat: 'Display'),
    (id: 'gf:Bricolage Grotesque', label: 'Bricolage (GF Live)', cat: 'Sans'),
    (id: 'gf:Chakra Petch', label: 'Chakra Petch (GF Live)', cat: 'Futuristic'),
    (id: 'gf:Anton', label: 'Anton (GF Live)', cat: 'Display'),
    (id: 'gf:Archivo Black', label: 'Archivo Black (GF Live)', cat: 'Display'),
    (id: 'gf:Audiowide', label: 'Audiowide (GF Live)', cat: 'Futuristic'),
    (id: 'gf:Caveat', label: 'Caveat (GF Live)', cat: 'Script'),
    (id: 'gf:Cormorant Garamond', label: 'Cormorant (GF Live)', cat: 'Serif'),
    (id: 'gf:JetBrains Mono', label: 'JetBrains Mono (GF)', cat: 'Futuristic'),
  ];

  @override
  void initState() {
    super.initState();
    _loadSplineShader();
  }

  Future<void> _loadSplineShader() async {
    try {
      final prog = await ui.FragmentProgram.fromAsset(
        'shaders/spline_3d_matcap.frag',
      );
      if (mounted) {
        setState(() => _splineShaderProg = prog);
      }
    } catch (_) {
      // Safe fallback to CustomPainter 3D projection when headless/unavailable.
    }
  }

  void _onSpringTick() {
    if (!mounted) return;
    setState(() {
      _springCardOffset = Offset(0, _springAnimCtrl.value);
    });
  }

  void _runSpringSnapback(double startOffset) {
    final sim = SpringSimulation(
      SpringDescription(
        mass: _springMass,
        stiffness: _springStiffness,
        damping: _springDamping,
      ),
      startOffset,
      0.0,
      0.0,
    );
    _springAnimCtrl.animateWith(sim);
  }

  @override
  void dispose() {
    _springAnimCtrl.dispose();
    _commentCtrl.dispose();
    _cmsTitleCtrl.dispose();
    _cmsValCtrl.dispose();
    _aiPromptCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    return AnimatedBuilder(
      animation: Listenable.merge([ctrl, FleetSyncService.instance]),
      builder: (context, _) {
        final selId = ctrl.selectedId ?? 'CheckIn';
        final mq = MediaQuery.of(context);
        final isWide = mq.size.width >= 680;
        return Dialog(
          key: const ValueKey('studio-pro-ide-dialog'),
          insetPadding: EdgeInsets.symmetric(
            horizontal: isWide ? 18 : 6,
            vertical: isWide ? 16 : 8,
          ),
          backgroundColor: Colors.transparent,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                width: double.infinity,
                height: (mq.size.height * 0.92).clamp(440.0, 920.0),
                decoration: BoxDecoration(
                  color: const Color(0xEE0B1120),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _workbenches[_workbench].accent.withValues(
                      alpha: 0.65,
                    ),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.6),
                      blurRadius: 28,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildTopIdeBar(context, ctrl, selId),
                    _buildWorkbenchSwitcher(ctrl),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(10),
                        child: switch (_workbench) {
                          0 => _buildFigmaWorkbench(context, ctrl, selId),
                          1 => _buildFramerWorkbench(context, ctrl, selId),
                          2 => _buildSplineWorkbench(context, ctrl, selId),
                          3 => _buildXdWorkbench(context, ctrl, selId),
                          4 => _buildCanvaFontsWorkbench(context, ctrl, selId),
                          _ => _buildAiOssWorkbench(context, ctrl, selId),
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopIdeBar(
    BuildContext context,
    LayoutDebugController ctrl,
    String selId,
  ) {
    final fleet = FleetSyncService.instance;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 8, 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        ),
      ),
      child: Row(
        children: [
          Icon(
            _workbenches[_workbench].icon,
            size: 16,
            color: _workbenches[_workbench].accent,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'BAD GYM Pro IDE · Target: $selId · #${fleet.channelId}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.2,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Undo',
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            padding: const EdgeInsets.all(4),
            onPressed: ctrl.canUndo ? ctrl.undo : null,
            icon: Icon(
              Icons.undo_rounded,
              size: 16,
              color: ctrl.canUndo ? Colors.white : Colors.white24,
            ),
          ),
          IconButton(
            tooltip: 'Redo',
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            padding: const EdgeInsets.all(4),
            onPressed: ctrl.canRedo ? ctrl.redo : null,
            icon: Icon(
              Icons.redo_rounded,
              size: 16,
              color: ctrl.canRedo ? Colors.white : Colors.white24,
            ),
          ),
          InkWell(
            key: const ValueKey('ide-sync-user-btn'),
            borderRadius: BorderRadius.circular(8),
            onTap: () async {
              await ctrl.publishLiveSyncToUser();
              final pkg = await ctrl.exportLiveSyncPackageJson();
              final ok = await fleet.pushSpecToFleet(pkg, reason: 'pro-ide');
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? 'Live pushed from Pro IDE to all User phones!'
                            : 'Live synced locally to User app.',
                      ),
                      duration: const Duration(milliseconds: 1400),
                    ),
                  );
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Push',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 9.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            key: const ValueKey('ide-export-btn'),
            borderRadius: BorderRadius.circular(8),
            onTap: () => StudioCanvaExportSheet.show(context, ctrl),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF0EA5E9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Export',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 9.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 2),
          IconButton(
            key: const ValueKey('ide-close-btn'),
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            padding: const EdgeInsets.all(4),
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(
              Icons.close_rounded,
              color: Colors.white70,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkbenchSwitcher(LayoutDebugController ctrl) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      color: Colors.black.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < _workbenches.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 5),
                    child: InkWell(
                      key: ValueKey('ide-workbench-tab-$i'),
                      borderRadius: BorderRadius.circular(9),
                      onTap: () => setState(() => _workbench = i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _workbench == i
                              ? _workbenches[i].accent.withValues(alpha: 0.25)
                              : Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: _workbench == i
                                ? _workbenches[i].accent
                                : Colors.white24,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _workbenches[i].icon,
                              size: 13,
                              color: _workbenches[i].accent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _workbenches[i].label,
                              style: TextStyle(
                                color: _workbench == i
                                    ? Colors.white
                                    : Colors.white70,
                                fontSize: 10.0,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                const Text(
                  'Target: ',
                  style: TextStyle(color: Colors.white54, fontSize: 9.2),
                ),
                for (final t in const [
                  'CheckIn',
                  'Freeze',
                  'Info',
                  'Pay+Promo',
                  'Progress',
                  'Attend',
                  'Workout',
                  'PayKPI',
                  'Body',
                  'Rail',
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _ideChip(
                      t,
                      active: ctrl.selectedId == t,
                      onTap: () => ctrl.selectElement(t),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFigmaWorkbench(
    BuildContext context,
    LayoutDebugController ctrl,
    String selId,
  ) {
    final ov = ctrl.overrideFor(selId);
    final boolPath = ProBoolPathOps.combineShapes(
      operation: ProBoolPathOps.operationFromIndex(_boolOpIndex),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            for (final mode in const ['Design', 'Prototype', 'Dev'])
              _ideChip(
                mode,
                key: ValueKey('figma-ide-mode-$mode'),
                active: _figmaMode == mode,
                color: const Color(0xFF38BDF8),
                onTap: () => setState(() => _figmaMode = mode),
              ),
            _ideChip(
              ov.locked ? 'Locked' : 'Unlocked',
              active: ov.locked,
              color: const Color(0xFFF59E0B),
              onTap: () =>
                  ctrl.updateElement(selId, ov.copyWith(locked: !ov.locked)),
            ),
            _ideChip(
              ov.hidden ? 'Hidden' : 'Visible',
              active: !ov.hidden,
              color: const Color(0xFF10B981),
              onTap: () =>
                  ctrl.updateElement(selId, ov.copyWith(hidden: !ov.hidden)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _sectionCard(
          title: 'Constraints & 4-Edge Clip/Overflow ($selId)',
          accent: const Color(0xFF38BDF8),
          child: Wrap(
            spacing: 5,
            runSpacing: 5,
            children: [
              _ideChip(
                'Clip Top: ${ov.effectiveEdgeClip(true, 'top') ? "ON" : "OVERFLOW"}',
                active: ov.effectiveEdgeClip(true, 'top'),
                onTap: () => ctrl.setPerEdgeClip([
                  selId,
                ], top: !ov.effectiveEdgeClip(true, 'top')),
              ),
              _ideChip(
                'Clip Right: ${ov.effectiveEdgeClip(true, 'right') ? "ON" : "OVERFLOW"}',
                active: ov.effectiveEdgeClip(true, 'right'),
                onTap: () => ctrl.setPerEdgeClip([
                  selId,
                ], right: !ov.effectiveEdgeClip(true, 'right')),
              ),
              _ideChip(
                'Clip Bottom: ${ov.effectiveEdgeClip(true, 'bottom') ? "ON" : "OVERFLOW"}',
                active: ov.effectiveEdgeClip(true, 'bottom'),
                onTap: () => ctrl.setPerEdgeClip([
                  selId,
                ], bottom: !ov.effectiveEdgeClip(true, 'bottom')),
              ),
              _ideChip(
                'Clip Left: ${ov.effectiveEdgeClip(true, 'left') ? "ON" : "OVERFLOW"}',
                active: ov.effectiveEdgeClip(true, 'left'),
                onTap: () => ctrl.setPerEdgeClip([
                  selId,
                ], left: !ov.effectiveEdgeClip(true, 'left')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _sectionCard(
          title:
              'Figma Variables Mode & Skia Path.combine Boolean Vector Studio',
          accent: const Color(0xFF6366F1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final vm in ProEcosystemCatalog.variableModes)
                    _ideChip(
                      vm.label,
                      active: ctrl.activeVariableModeId == vm.id,
                      onTap: () => ctrl.applyProVariableMode(vm),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    width: 112,
                    height: 92,
                    decoration: BoxDecoration(
                      color: const Color(0xFF060B16),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: CustomPaint(
                      painter: _BooleanPreviewPainter(
                        path: boolPath,
                        fillColor: Color(
                          ctrl.effectiveDesignTheme.accentPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        for (final op in const [
                          (1, 'Union'),
                          (2, 'Subtract'),
                          (3, 'Intersect'),
                          (4, 'XOR'),
                        ])
                          _ideChip(
                            op.$2,
                            key: ValueKey('ide-bool-op-${op.$1}'),
                            active: _boolOpIndex == op.$1,
                            color: const Color(0xFF6366F1),
                            onTap: () => setState(() => _boolOpIndex = op.$1),
                          ),
                        _ideChip(
                          '+ Spawn Shape',
                          key: const ValueKey('ide-bool-spawn-btn'),
                          active: true,
                          color: const Color(0xFF22C55E),
                          onTap: () => ctrl.spawnBooleanVectorShape(
                            _boolOpIndex,
                            targetId: selId,
                          ),
                        ),
                        _ideChip(
                          'Bezier Pen Tool',
                          active: false,
                          color: const Color(0xFF0EA5E9),
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (_) => Dialog(
                              backgroundColor: const Color(0xFF0F172A),
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: SizedBox(
                                  height: 360,
                                  child: StudioVectorPathPanel(ctrl: ctrl),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _sectionCard(
          title: 'Spatial Comment Pins (${ctrl.commentPins.length})',
          accent: const Color(0xFFF59E0B),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentCtrl,
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Comment on $selId...',
                        hintStyle: const TextStyle(color: Colors.white38),
                        filled: true,
                        fillColor: Colors.black38,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _ideChip(
                    'Pin',
                    active: true,
                    color: const Color(0xFFF59E0B),
                    onTap: () {
                      final msg = _commentCtrl.text.trim().isEmpty
                          ? 'Review $selId spacing'
                          : _commentCtrl.text.trim();
                      ctrl.addCommentPin(selId, msg);
                      _commentCtrl.clear();
                    },
                  ),
                ],
              ),
              if (ctrl.commentPins.isNotEmpty) ...[
                const SizedBox(height: 6),
                for (final pin in ctrl.commentPins.take(4))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      children: [
                        Icon(
                          pin.resolved
                              ? Icons.check_circle_rounded
                              : Icons.chat_bubble_rounded,
                          size: 13,
                          color: pin.resolved
                              ? const Color(0xFF4ADE80)
                              : const Color(0xFFFBBF24),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            '[${pin.targetId}] ${pin.message}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 9.5,
                            ),
                          ),
                        ),
                        _ideChip(
                          pin.resolved ? 'Reopen' : 'Resolve',
                          active: !pin.resolved,
                          onTap: () => ctrl.toggleCommentResolved(pin.id),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
        if (_figmaMode == 'Dev') ...[
          const SizedBox(height: 8),
          _sectionCard(
            title: 'Dev Mode · Generated Flutter & Token Spec',
            accent: const Color(0xFF0EA5E9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  StudioCodegenEngine.emitFlutterDart(ctrl),
                  maxLines: 10,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFE0F2FE),
                    fontSize: 8.8,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 4),
                _ideChip(
                  'Copy Full Flutter Code',
                  active: true,
                  onTap: () => Clipboard.setData(
                    ClipboardData(
                      text: StudioCodegenEngine.emitFlutterDart(ctrl),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFramerWorkbench(
    BuildContext context,
    LayoutDebugController ctrl,
    String selId,
  ) {
    final ov = ctrl.overrideFor(selId);
    final cms = ctrl.allCmsItems;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionCard(
          title: 'Live Spring Physics Sandbox (Drag Card Down to Snap Back)',
          accent: const Color(0xFFA855F7),
          child: Column(
            children: [
              Row(
                children: [
                  GestureDetector(
                    onVerticalDragUpdate: (d) {
                      setState(() {
                        _springCardOffset = Offset(
                          0,
                          (_springCardOffset.dy + d.delta.dy).clamp(
                            -40.0,
                            48.0,
                          ),
                        );
                      });
                    },
                    onVerticalDragEnd: (_) =>
                        _runSpringSnapback(_springCardOffset.dy),
                    child: Transform.translate(
                      offset: _springCardOffset,
                      child: Container(
                        width: 96,
                        height: 88,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFA855F7), Color(0xFF6366F1)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFFA855F7,
                              ).withValues(alpha: 0.45),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Text(
                            'Drag Me\nSpring Box',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      children: [
                        _slider(
                          'Stiffness ${_springStiffness.round()}',
                          _springStiffness,
                          80,
                          800,
                          (v) => setState(() => _springStiffness = v),
                        ),
                        _slider(
                          'Damping ${_springDamping.round()}',
                          _springDamping,
                          4,
                          40,
                          (v) => setState(() => _springDamping = v),
                        ),
                        _slider(
                          'Mass ${_springMass.toStringAsFixed(1)}',
                          _springMass,
                          0.5,
                          4.0,
                          (v) => setState(() => _springMass = v),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              StudioSpringCurveGraph(
                curveIndex: 0,
                stiffness: _springStiffness,
                damping: _springDamping,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  _ideChip(
                    'Test Snap',
                    key: const ValueKey('ide-spring-test-btn'),
                    active: true,
                    color: const Color(0xFFA855F7),
                    onTap: () => _runSpringSnapback(36.0),
                  ),
                  _ideChip(
                    'Apply Spring -> $selId',
                    active: ov.springDragEnabled,
                    color: const Color(0xFF22C55E),
                    onTap: () => ctrl.updateElement(
                      selId,
                      ov.copyWith(
                        springDragEnabled: true,
                        springStiffness: _springStiffness,
                        springDamping: _springDamping,
                      ),
                    ),
                  ),
                  _ideChip(
                    'Full Motion Playground',
                    active: false,
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (_) => Dialog(
                        backgroundColor: const Color(0xFF0F172A),
                        child: SizedBox(
                          height: 440,
                          child: StudioFramerMotionPlayground(ctrl: ctrl),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _sectionCard(
          title: 'CMS Collection Spreadsheet (${cms.length} Records)',
          accent: const Color(0xFF10B981),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _cmsTitleCtrl,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                      ),
                      decoration: const InputDecoration(
                        isDense: true,
                        hintText: 'CMS Title',
                        hintStyle: TextStyle(color: Colors.white38),
                        filled: true,
                        fillColor: Colors.black38,
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  SizedBox(
                    width: 84,
                    child: TextField(
                      controller: _cmsValCtrl,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                      ),
                      decoration: const InputDecoration(
                        isDense: true,
                        hintText: 'Metric',
                        hintStyle: TextStyle(color: Colors.white38),
                        filled: true,
                        fillColor: Colors.black38,
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  _ideChip(
                    '+ Row',
                    active: true,
                    color: const Color(0xFF10B981),
                    onTap: () {
                      final title = _cmsTitleCtrl.text.trim();
                      if (title.isEmpty) return;
                      ctrl.addCustomCmsItem(
                        ProCmsItem(
                          id: 'cms_${DateTime.now().millisecondsSinceEpoch}',
                          title: title,
                          subtitle: 'Custom CMS',
                          metricValue: _cmsValCtrl.text.trim().isEmpty
                              ? '100%'
                              : _cmsValCtrl.text.trim(),
                          ctaLabel: 'Open',
                          accentArgb: 0xFF38BDF8,
                        ),
                      );
                      _cmsTitleCtrl.clear();
                      _cmsValCtrl.clear();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              for (final item in cms)
                Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: Color(item.accentArgb),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${item.title} · ${item.metricValue}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.8,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      _ideChip(
                        'Bind',
                        active: true,
                        color: const Color(0xFF10B981),
                        onTap: () => ctrl.bindCmsItemToSelection(item),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSplineWorkbench(
    BuildContext context,
    LayoutDebugController ctrl,
    String selId,
  ) {
    final activeTheme = ctrl.effectiveDesignTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionCard(
          title: 'Interactive 3D GLSL MatCap Viewport (Drag to 360° Orbit)',
          accent: const Color(0xFF22C55E),
          child: Column(
            children: [
              GestureDetector(
                onPanUpdate: (d) {
                  setState(() {
                    _splineYaw += d.delta.dx * 0.014;
                    _splinePitch = (_splinePitch + d.delta.dy * 0.014).clamp(
                      -1.4,
                      1.4,
                    );
                  });
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    key: const ValueKey('ide-spline-3d-viewport'),
                    width: double.infinity,
                    height: 155,
                    child: CustomPaint(
                      painter: _Spline3DGpuPainter(
                        program: _splineShaderProg,
                        pitch: _splinePitch,
                        yaw: _splineYaw,
                        shapeKind: _splineShape,
                        matcapMode: _splineMatcap,
                        fresnel: _splineFresnel,
                        fog: _splineFog,
                        primary: Color(activeTheme.accentPrimary),
                        accent: Color(activeTheme.accentSecondary),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final sp in const [
                    (0, 'Sphere'),
                    (1, 'Torus'),
                    (2, 'Cube'),
                  ])
                    _ideChip(
                      sp.$2,
                      key: ValueKey('ide-spline-shape-${sp.$1}'),
                      active: _splineShape == sp.$1,
                      color: const Color(0xFF22C55E),
                      onTap: () => setState(() => _splineShape = sp.$1),
                    ),
                  for (
                    var m = 0;
                    m < ProEcosystemCatalog.splineMatcapNames.length;
                    m++
                  )
                    _ideChip(
                      ProEcosystemCatalog.splineMatcapNames[m],
                      key: ValueKey('ide-spline-matcap-$m'),
                      active: _splineMatcap == m,
                      color: const Color(0xFF38BDF8),
                      onTap: () => setState(() => _splineMatcap = m),
                    ),
                ],
              ),
              _slider(
                'Fresnel Rim ${(_splineFresnel * 100).round()}%',
                _splineFresnel,
                0.0,
                1.0,
                (v) => setState(() => _splineFresnel = v),
              ),
              _slider(
                'Volumetric Fog ${(_splineFog * 100).round()}%',
                _splineFog,
                0.0,
                1.0,
                (v) => setState(() => _splineFog = v),
              ),
              Wrap(
                spacing: 5,
                runSpacing: 5,
                children: [
                  _ideChip(
                    'Apply 3D & MatCap -> $selId',
                    active: true,
                    color: const Color(0xFF22C55E),
                    onTap: () {
                      final cur = ctrl.overrideFor(selId);
                      ctrl.updateElement(
                        selId,
                        cur.copyWith(
                          tiltXDeg: (_splinePitch * 22).clamp(-35.0, 35.0),
                          tiltYDeg: (_splineYaw * 22).clamp(-35.0, 35.0),
                          matcapPreset: _splineMatcap,
                          fresnelRim: _splineFresnel,
                          extrudeDepth: 10.0,
                        ),
                      );
                    },
                  ),
                  _ideChip(
                    'Radial Cloner ($_clonerCount)',
                    active: false,
                    color: const Color(0xFFA855F7),
                    onTap: () => ctrl.cloneSplinePattern('radial'),
                  ),
                  _ideChip(
                    'Count: $_clonerCount',
                    active: true,
                    onTap: () => setState(
                      () => _clonerCount = _clonerCount >= 8
                          ? 3
                          : _clonerCount + 1,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _sectionCard(
          title:
              'Trigger -> Action Event Node Rules (${ctrl.eventRules.length})',
          accent: const Color(0xFF38BDF8),
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final action in const [
                'Bounce',
                'Flip3D',
                'Spin360',
                'PulseGlow',
              ])
                _ideChip(
                  'OnTap -> $action',
                  active: ctrl.eventRules.any(
                    (r) => r.targetId == selId && r.action == action,
                  ),
                  onTap: () => ctrl.setProEventRule(selId, 'OnTap', action),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildXdWorkbench(
    BuildContext context,
    LayoutDebugController ctrl,
    String selId,
  ) {
    final ov = ctrl.overrideFor(selId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionCard(
          title:
              'Artboard Flow Wiring Map ($selId -> ${ov.tapModule ?? "None"})',
          accent: const Color(0xFFEC4899),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                height: 112,
                decoration: BoxDecoration(
                  color: const Color(0xFF060B16),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white24),
                ),
                child: CustomPaint(
                  painter: _XdFlowDiagramPainter(
                    sourceLabel: selId,
                    targetModule: ov.tapModule ?? 'none',
                    durationMs: ctrl.xdAutoAnimateMs,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final m in const [
                    null,
                    'attendance',
                    'workouts',
                    'payments',
                    'body',
                  ])
                    _ideChip(
                      m ?? 'Unlink',
                      active: ov.tapModule == m,
                      color: const Color(0xFFEC4899),
                      onTap: () => ctrl.updateElement(
                        selId,
                        m == null
                            ? ov.copyWith(clearTapModule: true)
                            : ov.copyWith(tapModule: m),
                      ),
                    ),
                  for (final ms in const [220, 380, 560])
                    _ideChip(
                      '${ms}ms',
                      active: ctrl.xdAutoAnimateMs == ms,
                      color: const Color(0xFF38BDF8),
                      onTap: () => ctrl.setXdAutoAnimateMs(ms),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _sectionCard(
          title: 'Master-Synced Repeat Grid ($_gridCols × $_gridRows)',
          accent: const Color(0xFF8B5CF6),
          child: Column(
            children: [
              _slider(
                'Grid Columns: $_gridCols',
                _gridCols.toDouble(),
                1,
                3,
                (v) => setState(() => _gridCols = v.round()),
              ),
              _slider(
                'Grid Rows: $_gridRows',
                _gridRows.toDouble(),
                1,
                3,
                (v) => setState(() => _gridRows = v.round()),
              ),
              _slider(
                'Gutter ${_gridGap.round()}dp',
                _gridGap,
                2,
                24,
                (v) => setState(() => _gridGap = v),
              ),
              Wrap(
                spacing: 5,
                runSpacing: 5,
                children: [
                  _ideChip(
                    'Generate Repeat Grid',
                    key: const ValueKey('ide-xd-repeat-grid-btn'),
                    active: true,
                    color: const Color(0xFF8B5CF6),
                    onTap: () => ctrl.createRepeatGrid(
                      cols: _gridCols,
                      rows: _gridRows,
                      gap: _gridGap,
                    ),
                  ),
                  _ideChip(
                    'Sync -> All Peers',
                    active: false,
                    onTap: () => ctrl.syncStyleToPeerGroup(selId),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCanvaFontsWorkbench(
    BuildContext context,
    LayoutDebugController ctrl,
    String selId,
  ) {
    final textId = ctrl.textTargetFor(selId);
    final textOv = ctrl.overrideFor(textId);
    final q = _fontQuery.trim().toLowerCase();
    final filteredFonts = _fontCatalog.where((f) {
      final catOk = _fontCat == 'All' || f.cat == _fontCat;
      final qOk =
          q.isEmpty ||
          f.label.toLowerCase().contains(q) ||
          f.id.toLowerCase().contains(q);
      return catOk && qOk;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionCard(
          title:
              'Canva Pro Font Studio (${filteredFonts.length} Offline + Google Fonts Live)',
          accent: const Color(0xFFF59E0B),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: _ideChip(
                  'Export PNG / GIF / MP4',
                  key: const ValueKey('ide-canva-export-btn'),
                  active: true,
                  color: const Color(0xFF38BDF8),
                  onTap: () => StudioCanvaExportSheet.show(context, ctrl),
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                key: const ValueKey('ide-font-search-input'),
                onChanged: (v) => setState(() => _fontQuery = v),
                style: const TextStyle(color: Colors.white, fontSize: 11),
                decoration: InputDecoration(
                  isDense: true,
                  prefixIcon: const Icon(
                    Icons.search,
                    size: 15,
                    color: Colors.white54,
                  ),
                  hintText: 'Search Google Fonts & bundled pro typefaces...',
                  hintStyle: const TextStyle(
                    color: Colors.white38,
                    fontSize: 10,
                  ),
                  filled: true,
                  fillColor: Colors.black38,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final c in const [
                    'All',
                    'Futuristic',
                    'Display',
                    'Sans',
                    'Serif',
                    'Script',
                  ])
                    _ideChip(
                      c,
                      active: _fontCat == c,
                      color: const Color(0xFFF59E0B),
                      onTap: () => setState(() => _fontCat = c),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black38,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'BAD GYM PREVIEW · $textId',
                  style: ctrl.resolveElementTextStyle(
                    textId,
                    const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final f in filteredFonts)
                    _ideChip(
                      f.label,
                      key: ValueKey('ide-font-chip-${f.id}'),
                      active: textOv.fontFamily == f.id,
                      color: const Color(0xFF0EA5E9),
                      onTap: () => ctrl.updateElement(
                        textId,
                        textOv.copyWith(fontFamily: f.id),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final fx in const [
                    (0, 'None'),
                    (1, 'Shadow'),
                    (2, 'Lift'),
                    (3, 'Hollow'),
                    (4, 'Splice'),
                    (5, 'Echo'),
                    (6, 'Glitch'),
                    (7, 'Neon'),
                  ])
                    _ideChip(
                      fx.$2,
                      active: textOv.textFxStyle == fx.$1,
                      color: const Color(0xFFEC4899),
                      onTap: () => ctrl.updateElement(
                        textId,
                        textOv.copyWith(textFxStyle: fx.$1),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _sectionCard(
          title:
              'Canva Data Chart Preview & Pinterest 420->360dp Reference Adapter',
          accent: const Color(0xFFEC4899),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 76,
                child: BarChart(
                  BarChartData(
                    gridData: const FlGridData(show: false),
                    titlesData: const FlTitlesData(show: false),
                    borderData: FlBorderData(show: false),
                    barGroups: [
                      for (var i = 0; i < 6; i++)
                        BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: [4.5, 6.2, 5.1, 8.0, 6.8, 9.2][i],
                              width: 14,
                              color: Color(
                                ctrl.effectiveDesignTheme.accentPrimary,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (
                    var i = 0;
                    i < ReferenceUiDecoder.kPinterestExtractedThemes.length;
                    i++
                  )
                    _ideChip(
                      ReferenceUiDecoder.kPinterestExtractedThemes[i].name,
                      active:
                          ctrl.effectiveDesignTheme.name ==
                          ReferenceUiDecoder.kPinterestExtractedThemes[i].name,
                      color: const Color(0xFFEC4899),
                      onTap: () => ctrl.applyDecodedReferenceTheme(
                        ReferenceUiDecoder.kPinterestExtractedThemes[i],
                        fontScale: 0.92,
                      ),
                    ),
                  for (final mr in ReferenceUiDecoder.kMagicResizePresets)
                    _ideChip(
                      mr.label,
                      active: false,
                      color: const Color(0xFF7C3AED),
                      onTap: () {
                        ctrl.setStudioDeviceProfile(mr.deviceProfileIndex);
                        ctrl.setPreviewWidth(mr.widthDp);
                        ctrl.update(fontScale: mr.fontScale);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAiOssWorkbench(
    BuildContext context,
    LayoutDebugController ctrl,
    String selId,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionCard(
          title: 'Stitch AI UI Architect · Full Theme & Concept Synthesizer',
          accent: const Color(0xFF6366F1),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('ide-ai-prompt-input'),
                      controller: _aiPromptCtrl,
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                      decoration: const InputDecoration(
                        isDense: true,
                        hintText:
                            'Describe full style: obsidian neon / emerald glass...',
                        hintStyle: TextStyle(
                          color: Colors.white38,
                          fontSize: 10,
                        ),
                        filled: true,
                        fillColor: Colors.black38,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _ideChip(
                    'Generate UI',
                    key: const ValueKey('ide-ai-generate-btn'),
                    active: true,
                    color: const Color(0xFF6366F1),
                    onTap: () => ctrl.applyStitchPrompt(
                      _aiPromptCtrl.text.trim().isEmpty
                          ? 'obsidian glass neon 3d'
                          : _aiPromptCtrl.text.trim(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  _ideChip(
                    'Open Full AI Copilot',
                    active: true,
                    color: const Color(0xFF0EA5E9),
                    onTap: () {
                      Navigator.of(context).pop();
                      ctrl.openAiPanel();
                    },
                  ),
                  _ideChip(
                    'FX Shader Lab (13 Modes)',
                    active: false,
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (_) => Dialog(
                        backgroundColor: const Color(0xFF0F172A),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: SizedBox(
                            height: 360,
                            child: StudioEffectsGlassNeumorphicPanel(
                              ctrl: ctrl,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _sectionCard(
          title: 'Open-Source GitHub & Ecosystem Plugins Directory',
          accent: const Color(0xFF10B981),
          child: SizedBox(
            height: 220,
            child: StudioOpenReposDirectory(
              onOpenUrl: (url) {
                Clipboard.setData(ClipboardData(text: url));
                if (mounted) {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text('Repo URL copied: $url'),
                        duration: const Duration(milliseconds: 1400),
                      ),
                    );
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionCard({
    required String title,
    required Color accent,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: accent,
              fontSize: 10.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }

  Widget _slider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return Row(
      children: [
        SizedBox(
          width: 108,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 9.2),
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderThemeData(
              trackHeight: 2.2,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _ideChip(
    String label, {
    required bool active,
    required VoidCallback onTap,
    Color color = const Color(0xFF38BDF8),
    Key? key,
  }) {
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(7),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7.5, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? color.withValues(alpha: 0.88)
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: active ? color : Colors.white24),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : Colors.white70,
            fontSize: 9.2,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _BooleanPreviewPainter extends CustomPainter {
  const _BooleanPreviewPainter({required this.path, required this.fillColor});

  final ui.Path path;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = path.getBounds();
    if (bounds.isEmpty) return;
    final sx = (size.width * 0.72) / bounds.width;
    final sy = (size.height * 0.72) / bounds.height;
    final s = math.min(sx, sy);
    canvas.save();
    canvas.translate(
      (size.width - bounds.width * s) / 2 - bounds.left * s,
      (size.height - bounds.height * s) / 2 - bounds.top * s,
    );
    canvas.scale(s, s);
    canvas.drawPath(
      path,
      Paint()
        ..color = fillColor.withValues(alpha: 0.85)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 1.6 / s
        ..style = PaintingStyle.stroke,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BooleanPreviewPainter old) =>
      old.path != path || old.fillColor != fillColor;
}

class _Spline3DGpuPainter extends CustomPainter {
  const _Spline3DGpuPainter({
    required this.program,
    required this.pitch,
    required this.yaw,
    required this.shapeKind,
    required this.matcapMode,
    required this.fresnel,
    required this.fog,
    required this.primary,
    required this.accent,
  });

  final ui.FragmentProgram? program;
  final double pitch;
  final double yaw;
  final int shapeKind;
  final int matcapMode;
  final double fresnel;
  final double fog;
  final Color primary;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (program != null) {
      final shader = program!.fragmentShader();
      shader
        ..setFloat(0, size.width)
        ..setFloat(1, size.height)
        ..setFloat(2, pitch)
        ..setFloat(3, yaw)
        ..setFloat(4, shapeKind.toDouble())
        ..setFloat(5, matcapMode.toDouble())
        ..setFloat(6, fresnel)
        ..setFloat(7, fog)
        ..setFloat(8, primary.r)
        ..setFloat(9, primary.g)
        ..setFloat(10, primary.b)
        ..setFloat(11, accent.r)
        ..setFloat(12, accent.g)
        ..setFloat(13, accent.b);
      canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
      return;
    }

    // Crisp fallback when FragmentProgram shader isn't loaded (headless test/CPU)
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          colors: [const Color(0xFF060B16), primary.withValues(alpha: 0.25)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Offset.zero & size),
    );
    final center = Offset(size.width / 2, size.height / 2);
    final rx = 44.0 * math.cos(yaw).abs().clamp(0.45, 1.0);
    final ry = 44.0 * math.cos(pitch).abs().clamp(0.45, 1.0);
    final rect = Rect.fromCenter(center: center, width: rx * 2, height: ry * 2);
    canvas.drawOval(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          colors: [Colors.white, primary, accent.withValues(alpha: 0.7)],
        ).createShader(rect),
    );
    canvas.drawOval(
      rect,
      Paint()
        ..color = accent.withValues(alpha: fresnel)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  @override
  bool shouldRepaint(covariant _Spline3DGpuPainter old) =>
      old.program != program ||
      old.pitch != pitch ||
      old.yaw != yaw ||
      old.shapeKind != shapeKind ||
      old.matcapMode != matcapMode ||
      old.fresnel != fresnel ||
      old.fog != fog ||
      old.primary != primary ||
      old.accent != accent;
}

class _XdFlowDiagramPainter extends CustomPainter {
  const _XdFlowDiagramPainter({
    required this.sourceLabel,
    required this.targetModule,
    required this.durationMs,
  });

  final String sourceLabel;
  final String targetModule;
  final int durationMs;

  @override
  void paint(Canvas canvas, Size size) {
    final p1 = Rect.fromLTWH(16, 28, 96, 54);
    final p2 = Rect.fromLTWH(size.width - 112, 28, 96, 54);

    void drawNode(Rect r, String title, Color c) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(10)),
        Paint()..color = c.withValues(alpha: 0.25),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(10)),
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: r.width - 8);
      tp.paint(
        canvas,
        Offset(
          r.left + (r.width - tp.width) / 2,
          r.top + (r.height - tp.height) / 2,
        ),
      );
    }

    drawNode(p1, sourceLabel, const Color(0xFF38BDF8));
    drawNode(p2, targetModule.toUpperCase(), const Color(0xFFEC4899));

    final wire = ui.Path()
      ..moveTo(p1.right, p1.center.dy)
      ..cubicTo(
        p1.right + 36,
        p1.center.dy - 24,
        p2.left - 36,
        p2.center.dy + 24,
        p2.left,
        p2.center.dy,
      );
    canvas.drawPath(
      wire,
      Paint()
        ..color = const Color(0xFFEC4899)
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke,
    );
    final msPainter = TextPainter(
      text: TextSpan(
        text: 'Auto-Animate ${durationMs}ms',
        style: const TextStyle(color: Color(0xFFF9A8D4), fontSize: 8.5),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    msPainter.paint(canvas, Offset((size.width - msPainter.width) / 2, 10));
  }

  @override
  bool shouldRepaint(covariant _XdFlowDiagramPainter old) =>
      old.sourceLabel != sourceLabel ||
      old.targetModule != targetModule ||
      old.durationMs != durationMs;
}
