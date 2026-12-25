import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_glass/flutter_glass.dart';
import 'package:flutter_neumorphic_plus/flutter_neumorphic.dart' as neu;
import 'package:flutter_shaders_ui/flutter_shaders_ui.dart';
import 'package:path_editor/path_editor.dart';

import 'studio_controller.dart';
import 'studio_live_fx_renderer.dart';
import 'studio_models.dart';

/// Interactive **Bezier & Pen Tool Vector Path Studio** powered by
/// `NicolaVerbeeck/flutter_path_editor` (`path_editor: ^1.1.1`, MIT).
///
/// Supports node & Bezier handle editing (`PathTool.select`), Pen point
/// insertion & path closing (`PathTool.pen`), built-in UI shape presets,
/// undo/redo, and SVG path string copy/export.
class StudioVectorPathPanel extends StatefulWidget {
  const StudioVectorPathPanel({super.key, this.ctrl});

  final LayoutDebugController? ctrl;

  @override
  State<StudioVectorPathPanel> createState() => _StudioVectorPathPanelState();
}

class _StudioVectorPathPanelState extends State<StudioVectorPathPanel> {
  static const List<({String name, String svg})>
  _presets = <({String name, String svg})>[
    (
      name: 'Wave Banner',
      svg: 'M 20 80 C 80 15, 160 140, 240 60 L 240 160 L 20 160 Z',
    ),
    (
      name: 'Pill Badge',
      svg:
          'M 40 40 L 200 40 C 235 40, 235 120, 200 120 L 40 120 C 5 120, 5 40, 40 40 Z',
    ),
    (name: 'Gem Crest', svg: 'M 130 20 L 220 70 L 195 160 L 65 160 L 40 70 Z'),
    (
      name: 'Bolt Icon',
      svg: 'M 145 15 L 65 100 L 122 100 L 105 170 L 195 82 L 136 82 Z',
    ),
  ];

  late final PathEditorController _pathCtrl;
  int _selectedPreset = 0;
  String? _status;

  @override
  void initState() {
    super.initState();
    _pathCtrl = PathEditorController.fromSvg(
      _presets.first.svg,
      tool: PathTool.select,
    );
  }

  @override
  void dispose() {
    _pathCtrl.dispose();
    super.dispose();
  }

  Widget _chip(
    String label, {
    required bool active,
    required VoidCallback onTap,
    Color color = const Color(0xFF38BDF8),
    Key? key,
  }) {
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active ? color : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? Colors.white : Colors.white24),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : Colors.white70,
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<PathTool>(
      valueListenable: _pathCtrl.toolListenable,
      builder: (context, activeTool, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _chip(
                    'Select / Nodes',
                    key: const ValueKey('vec-tool-select'),
                    active: activeTool == PathTool.select,
                    color: const Color(0xFF2563EB),
                    onTap: () => _pathCtrl.tool = PathTool.select,
                  ),
                  const SizedBox(width: 5),
                  _chip(
                    'Pen Tool',
                    key: const ValueKey('vec-tool-pen'),
                    active: activeTool == PathTool.pen,
                    color: const Color(0xFF10B981),
                    onTap: () => _pathCtrl.tool = PathTool.pen,
                  ),
                  const SizedBox(width: 5),
                  _chip(
                    'Undo',
                    active: _pathCtrl.canUndo,
                    color: const Color(0xFF6366F1),
                    onTap: () => setState(() => _pathCtrl.undo()),
                  ),
                  const SizedBox(width: 5),
                  _chip(
                    'Redo',
                    active: _pathCtrl.canRedo,
                    color: const Color(0xFF6366F1),
                    onTap: () => setState(() => _pathCtrl.redo()),
                  ),
                  const SizedBox(width: 5),
                  _chip(
                    'Copy SVG Path',
                    key: const ValueKey('vec-copy-svg-btn'),
                    active: true,
                    color: const Color(0xFFEC4899),
                    onTap: () async {
                      final d = _pathCtrl.svg;
                      final wrapped =
                          '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 260 180"><path d="$d" fill="#38BDF8" stroke="#FFFFFF" stroke-width="2"/></svg>';
                      await Clipboard.setData(ClipboardData(text: wrapped));
                      if (mounted) {
                        setState(
                          () => _status =
                              '✓ Copied vector SVG (${d.length} chars)',
                        );
                      }
                    },
                  ),
                  if (widget.ctrl != null) ...[
                    const SizedBox(width: 5),
                    _chip(
                      '+ Add to Canvas',
                      key: const ValueKey('vec-add-canvas-btn'),
                      active: true,
                      color: const Color(0xFF22C55E),
                      onTap: () {
                        final d = _pathCtrl.svg;
                        final wrapped =
                            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 260 180"><path d="$d" fill="#38BDF8" stroke="#FFFFFF" stroke-width="2"/></svg>';
                        widget.ctrl!.addVectorSvgShape(wrapped);
                        if (mounted) {
                          setState(
                            () => _status = '✓ Vector SVG placed on dashboard',
                          );
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 5),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < _presets.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 5),
                      child: _chip(
                        _presets[i].name,
                        key: ValueKey('vec-preset-$i'),
                        active: _selectedPreset == i,
                        color: const Color(0xFF0EA5E9),
                        onTap: () {
                          setState(() {
                            _selectedPreset = i;
                            _status = 'Loaded ${_presets[i].name}';
                          });
                          _pathCtrl.loadSvg(_presets[i].svg);
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Container(
                key: const ValueKey('vector-path-editor-canvas'),
                decoration: BoxDecoration(
                  color: const Color(0xFF071127),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white24),
                ),
                clipBehavior: Clip.antiAlias,
                child: PathEditor(
                  controller: _pathCtrl,
                  theme: const PathEditorThemeData(
                    strokeColor: Color(0xFF38BDF8),
                    strokeWidth: 2.5,
                    activeSegmentColor: Color(0xFF22C55E),
                    hoveredSegmentColor: Color(0xFFFACC15),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            ValueListenableBuilder<EditablePath>(
              valueListenable: _pathCtrl.pathListenable,
              builder: (_, path, __) {
                final d = path.toSvg();
                return Text(
                  _status ?? 'Path d: $d',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFBAE6FD),
                    fontSize: 9.5,
                    fontFamily: 'monospace',
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

/// Interactive **GPU Shaders (`flutter_shaders_ui`), Liquid Glass (`FlutterGlass`),
/// and 3D Neumorphic (`flutter_neumorphic_plus`) Effects Studio**.
class StudioEffectsGlassNeumorphicPanel extends StatefulWidget {
  const StudioEffectsGlassNeumorphicPanel({super.key, this.ctrl});

  final LayoutDebugController? ctrl;

  @override
  State<StudioEffectsGlassNeumorphicPanel> createState() =>
      _StudioEffectsGlassNeumorphicPanelState();
}

class _StudioEffectsGlassNeumorphicPanelState
    extends State<StudioEffectsGlassNeumorphicPanel> {
  static const List<String> _shaderModes = <String>[
    'Aurora GPU',
    'Mesh Shader',
    'Liquid Glass',
    'FrostBlur',
    'Glow Border',
    'Fire',
    'Water',
    'Wave',
    'Pulse',
    'Shimmer',
    'Glow Orb',
    'Ripple',
    'Neumorphic 3D',
  ];

  int _modeIdx = 0;
  double _glassBlur = 16;
  final double _glassFrost = 0.28;
  double _neuDepth = 7;
  neu.NeumorphicShape _neuShape = neu.NeumorphicShape.convex;
  bool _darkCanvas = true;
  String? _status;

  Widget _chip(
    String label, {
    required bool active,
    required VoidCallback onTap,
    Color color = const Color(0xFF6366F1),
    Key? key,
  }) {
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active ? color : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? Colors.white : Colors.white24),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : Colors.white70,
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _buildLiveEffectPreview() {
    const titleCard = Padding(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'BAD GYM · PRO FX',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
            ),
          ),
          SizedBox(height: 3),
          Text(
            'GLSL Shader · FlutterGlass · Neumorphic',
            style: TextStyle(color: Colors.white70, fontSize: 9.5),
          ),
        ],
      ),
    );

    switch (_modeIdx) {
      case 0:
        return AuroraEffect(
          intensity: 0.72,
          color1: const Color(0xFF00E676),
          color2: const Color(0xFF7C3AED),
          child: Center(child: titleCard),
        );
      case 1:
        return ShaderMeshGradient(
          colors: const [
            Color(0xFF2563EB),
            Color(0xFF9333EA),
            Color(0xFF06B6D4),
            Color(0xFFEC4899),
          ],
          child: Center(child: titleCard),
        );
      case 2:
        return Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0EA5E9), Color(0xFF7C3AED)],
                ),
              ),
            ),
            Center(
              child: GlassSurface(
                style: GlassStyle(
                  blurSigma: _glassBlur,
                  tintOpacity: _glassFrost,
                  corners: GlassCorners.continuous,
                  borderWidth: 1.4,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: titleCard,
              ),
            ),
          ],
        );
      case 3:
        return FrostedSurface(
          blurSigma: _glassBlur,
          frost: _glassFrost,
          child: Center(child: titleCard),
        );
      case 4:
        return Center(
          child: AnimatedGradientBorder(
            borderWidth: 2.5,
            glow: 0.45,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(14),
              ),
              child: titleCard,
            ),
          ),
        );
      case 5:
        return FireEffect(intensity: 0.7, child: Center(child: titleCard));
      case 6:
        return WaterEffect(child: Center(child: titleCard));
      case 7:
        return WaveBackground(
          color1: const Color(0xFF1D4ED8),
          color2: const Color(0xFF06B6D4),
          child: Center(child: titleCard),
        );
      case 8:
        return PulseEffect(child: Center(child: titleCard));
      case 9:
        return ShimmerEffect(child: Center(child: titleCard));
      case 10:
        return GlowOrb(child: Center(child: titleCard));
      case 11:
        return RippleEffect(child: Center(child: titleCard));
      default:
        final baseColor = _darkCanvas
            ? const Color(0xFF1E293B)
            : const Color(0xFFE2E8F0);
        final textColor = _darkCanvas ? Colors.white : const Color(0xFF0F172A);
        return Container(
          color: baseColor,
          alignment: Alignment.center,
          child: neu.Neumorphic(
            style: neu.NeumorphicStyle(
              shape: _neuShape,
              depth: _neuDepth,
              intensity: 0.75,
              boxShape: neu.NeumorphicBoxShape.roundRect(
                BorderRadius.circular(16),
              ),
              color: baseColor,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Neumorphic 3D Depth',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Shape: ${_neuShape.name} · Depth ${_neuDepth.toStringAsFixed(1)}',
                  style: TextStyle(
                    color: textColor.withValues(alpha: 0.72),
                    fontSize: 9.5,
                  ),
                ),
              ],
            ),
          ),
        );
    }
  }

  void _applyEffectToSelection() {
    final c = widget.ctrl;
    if (c == null) return;
    final id = c.selectedId;
    if (id == null) {
      setState(() => _status = 'Select a dashboard card/element first');
      return;
    }
    final ov = c.overrideFor(id);
    if (_modeIdx == 2 || _modeIdx == 3) {
      c.updateElement(
        id,
        ov.copyWith(
          fxPreset: 1,
          frostBlur: _glassBlur,
          bgOpacity: (1.0 - _glassFrost).clamp(0.18, 0.92),
          borderWidth: 1.3,
          borderColorValue: 0xAAFFFFFF,
        ),
      );
      setState(() => _status = '✓ Applied Liquid Glass to $id');
    } else if (_modeIdx == 4) {
      c.updateElement(
        id,
        ov.copyWith(
          fxPreset: 2,
          borderWidth: 2.0,
          borderColorValue: 0xFF38BDF8,
          shadowBlur: 18,
          shadowColorValue: 0x997C3AED,
        ),
      );
      setState(() => _status = '✓ Applied Neon Glow Border to $id');
    } else if (_modeIdx == 11) {
      c.updateElement(id, ov.copyWith(fxPreset: 6));
      setState(() => _status = '✓ Applied Ripple Shader FX to $id');
    } else if (_modeIdx == 12) {
      c.updateElement(
        id,
        ov.copyWith(
          fxPreset: 3,
          neumorph: true,
          shadowBlur: _neuDepth.abs() * 2.2,
          depthZ: _neuDepth.abs(),
          shadowColorValue: _darkCanvas ? 0x99000000 : 0x55475569,
          borderWidth: 1.0,
          borderColorValue: _darkCanvas ? 0x33FFFFFF : 0xAAFFFFFF,
        ),
      );
      setState(() => _status = '✓ Applied 3D Neumorphic depth to $id');
    } else if (_modeIdx == 8) {
      c.updateElement(id, ov.copyWith(fxPreset: 5));
      setState(() => _status = '✓ Applied Pulse Shader FX to $id');
    } else {
      c.updateElement(
        id,
        ov.copyWith(
          fxPreset: 4,
          animType: DebugAnimType.shimmer,
          shadowBlur: 16,
          shadowColorValue: 0x7738BDF8,
        ),
      );
      setState(() => _status = '✓ Applied Shader FX to $id');
    }
  }

  void _applyShaderToCanvasBg() {
    final c = widget.ctrl;
    if (c == null) return;
    final presetIdx = switch (_modeIdx) {
      0 => StudioCanvasShaderMode.aurora.index,
      1 => StudioCanvasShaderMode.meshGradient.index,
      2 || 3 => StudioCanvasShaderMode.frosted.index,
      5 => StudioCanvasShaderMode.fire.index,
      6 => StudioCanvasShaderMode.water.index,
      7 => StudioCanvasShaderMode.wave.index,
      8 => StudioCanvasShaderMode.pulse.index,
      10 => StudioCanvasShaderMode.glowOrb.index,
      _ => StudioCanvasShaderMode.aurora.index,
    };
    c.setCanvasShaderPreset(presetIdx);
    setState(
      () => _status =
          '✓ Canvas BG shader: ${StudioCanvasShaderMode.fromIndex(presetIdx).label}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < _shaderModes.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: _chip(
                    _shaderModes[i],
                    key: ValueKey('fx-mode-$i'),
                    active: _modeIdx == i,
                    color: i == 12
                        ? const Color(0xFF10B981)
                        : const Color(0xFF7C3AED),
                    onTap: () => setState(() => _modeIdx = i),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: ClipRRect(
            key: const ValueKey('effects-studio-preview'),
            borderRadius: BorderRadius.circular(14),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFF090F22),
                border: Border.all(color: Colors.white24),
                borderRadius: BorderRadius.circular(14),
              ),
              child: _buildLiveEffectPreview(),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 2,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 5,
                  ),
                ),
                child: _modeIdx == 12
                    ? Slider(
                        value: _neuDepth,
                        min: -12,
                        max: 12,
                        onChanged: (v) => setState(() => _neuDepth = v),
                      )
                    : Slider(
                        value: _glassBlur,
                        min: 2,
                        max: 30,
                        onChanged: (v) => setState(() => _glassBlur = v),
                      ),
              ),
            ),
            if (_modeIdx == 12) ...[
              _chip(
                _neuShape.name,
                active: true,
                color: const Color(0xFF0EA5E9),
                onTap: () {
                  const vals = neu.NeumorphicShape.values;
                  setState(
                    () => _neuShape =
                        vals[(vals.indexOf(_neuShape) + 1) % vals.length],
                  );
                },
              ),
              const SizedBox(width: 5),
              _chip(
                _darkCanvas ? 'Dark' : 'Light',
                active: !_darkCanvas,
                onTap: () => setState(() => _darkCanvas = !_darkCanvas),
              ),
            ] else
              _chip(
                'Blur ${_glassBlur.round()}dp',
                active: true,
                onTap: () => setState(() {
                  _glassBlur = _glassBlur >= 24 ? 8 : _glassBlur + 8;
                }),
              ),
            const SizedBox(width: 5),
            if (widget.ctrl != null) ...[
              _chip(
                'Canvas BG',
                key: const ValueKey('fx-apply-canvas-bg-btn'),
                active: true,
                color: const Color(0xFF0EA5E9),
                onTap: _applyShaderToCanvasBg,
              ),
              const SizedBox(width: 5),
              _chip(
                'Apply Card',
                key: const ValueKey('fx-apply-to-selected-btn'),
                active: true,
                color: const Color(0xFF22C55E),
                onTap: _applyEffectToSelection,
              ),
            ],
          ],
        ),
        if (_status != null)
          Text(
            _status!,
            style: const TextStyle(
              color: Color(0xFF6EE7B7),
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    );
  }
}
