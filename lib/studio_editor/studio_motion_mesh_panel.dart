import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mesh_gradient/mesh_gradient.dart';

import 'studio_controller.dart';

/// **Framer Motion-style Declarative Animation Studio** powered by
/// **`flutter_animate 4.5.2`** with live preview & optional Dart code toggle
/// (hidden by default for clean non-technical usability).
class StudioFramerMotionPlayground extends StatefulWidget {
  const StudioFramerMotionPlayground({super.key, this.ctrl});

  final LayoutDebugController? ctrl;

  @override
  State<StudioFramerMotionPlayground> createState() =>
      _StudioFramerMotionPlaygroundState();
}

class _StudioFramerMotionPlaygroundState
    extends State<StudioFramerMotionPlayground> {
  int _presetIdx = 0;
  int _replayTick = 0;
  double _durationMs = 600;
  bool _showCode = false;
  String? _status;

  static const _presets = <({String name, String code})>[
    (
      name: 'Spring Pop',
      code:
          '.animate().fadeIn(duration: {D}ms).scale(begin: Offset(0.8, 0.8), curve: Curves.easeOutBack)',
    ),
    (
      name: 'Fade Slide',
      code:
          '.animate().fadeIn(duration: {D}ms).slideY(begin: 0.25, curve: Curves.easeOutCubic)',
    ),
    (
      name: 'Blur In',
      code:
          '.animate().fadeIn(duration: {D}ms).blur(begin: Offset(8, 8), end: Offset.zero)',
    ),
    (
      name: 'Shimmer Glow',
      code: '.animate().shimmer(duration: {D}ms, color: Color(0x887DD3FC))',
    ),
    (
      name: 'Flip Card',
      code: '.animate().flipH(duration: {D}ms, curve: Curves.easeOutCubic)',
    ),
    (name: 'Shake Alert', code: '.animate().shake(duration: {D}ms, hz: 4)'),
  ];

  Widget _applyPreset(Widget card) {
    final dur = Duration(milliseconds: _durationMs.round());
    return switch (_presetIdx) {
      0 =>
        card
            .animate(key: ValueKey('fm-$_presetIdx-$_replayTick'))
            .fadeIn(duration: dur)
            .scale(
              begin: const Offset(0.75, 0.75),
              end: const Offset(1, 1),
              curve: Curves.easeOutBack,
            ),
      1 =>
        card
            .animate(key: ValueKey('fm-$_presetIdx-$_replayTick'))
            .fadeIn(duration: dur)
            .slideY(begin: 0.28, end: 0, curve: Curves.easeOutCubic),
      2 =>
        card
            .animate(key: ValueKey('fm-$_presetIdx-$_replayTick'))
            .fadeIn(duration: dur)
            .blur(begin: const Offset(8, 8), end: Offset.zero),
      3 =>
        card
            .animate(key: ValueKey('fm-$_presetIdx-$_replayTick'))
            .shimmer(duration: dur, color: const Color(0x997DD3FC)),
      4 =>
        card
            .animate(key: ValueKey('fm-$_presetIdx-$_replayTick'))
            .flipH(duration: dur, curve: Curves.easeOutCubic),
      _ =>
        card
            .animate(key: ValueKey('fm-$_presetIdx-$_replayTick'))
            .shake(duration: dur, hz: 4),
    };
  }

  @override
  Widget build(BuildContext context) {
    final snippet = _presets[_presetIdx].code.replaceAll(
      '{D}',
      _durationMs.round().toString(),
    );
    final previewCard = Container(
      width: 190,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E88FF), Color(0xFF7C3AED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white54),
        boxShadow: const [
          BoxShadow(
            color: Color(0x666366F1),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.bolt_rounded, color: Color(0xFFFDE047), size: 28),
          const SizedBox(height: 4),
          Text(
            _presets[_presetIdx].name,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          const Text(
            'Tap Replay or any preset',
            style: TextStyle(color: Color(0xFFDBEAFE), fontSize: 9.5),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            for (var i = 0; i < _presets.length; i++)
              InkWell(
                key: ValueKey('motion-preset-$i'),
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() {
                  _presetIdx = i;
                  _replayTick++;
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4.5,
                  ),
                  decoration: BoxDecoration(
                    color: _presetIdx == i
                        ? const Color(0xFF6366F1)
                        : const Color(0x991E293B),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _presetIdx == i ? Colors.white : Colors.white24,
                    ),
                  ),
                  child: Text(
                    _presets[i].name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: InkWell(
            onTap: () => setState(() => _replayTick++),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              key: const ValueKey('motion-live-stage'),
              decoration: BoxDecoration(
                color: const Color(0x880F172A),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white24),
              ),
              child: Center(child: _applyPreset(previewCard)),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const Text(
              'Speed',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 2,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 5,
                  ),
                ),
                child: Slider(
                  value: _durationMs,
                  min: 200,
                  max: 1600,
                  onChanged: (v) => setState(() => _durationMs = v),
                ),
              ),
            ),
            Text(
              '${_durationMs.round()}ms',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 5,
          runSpacing: 4,
          alignment: WrapAlignment.end,
          children: [
            InkWell(
              onTap: () => setState(() => _replayTick++),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF0EA5E9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Replay',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            if (widget.ctrl != null)
              InkWell(
                key: const ValueKey('motion-apply-canvas-btn'),
                onTap: () {
                  final c = widget.ctrl!;
                  final selId = c.selectedId ?? 'Portrait:Art';
                  final targets = c.multiMode && c.multiSelectedIds.isNotEmpty
                      ? c.multiSelectedIds
                      : [selId];
                  final presetName = _presets[_presetIdx].name;
                  final mapped = switch (presetName) {
                    'Spring Pop' => 'Spring Pop',
                    'Fade Slide' => 'Appear Slide',
                    'Blur In' => 'Float 3D',
                    'Shimmer Glow' => 'Shimmer',
                    'Flip Card' => 'Breathe',
                    _ => 'Glow Pulse',
                  };
                  c.applyFramerMotionPreset(targets, mapped);
                  setState(
                    () => _status =
                        '✓ Applied $presetName animation to ${targets.join(", ")}',
                  );
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF22C55E),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Apply Card',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            InkWell(
              key: const ValueKey('motion-toggle-code-btn'),
              onTap: () => setState(() => _showCode = !_showCode),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: _showCode
                      ? const Color(0xFF10B981)
                      : const Color(0x991E293B),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white24),
                ),
                child: Text(
                  _showCode ? 'Hide' : 'Code',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_showCode) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xE0071022),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Text(
                    snippet,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF7DD3FC),
                      fontSize: 9,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                key: const ValueKey('motion-copy-code-btn'),
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: snippet));
                  if (mounted) {
                    setState(() => _status = 'Copied animation code');
                  }
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Copy',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
        if (_status != null)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              _status!,
              style: const TextStyle(
                color: Color(0xFF047857),
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

/// **GPU Fragment-Shader Mesh Gradient Studio** powered by
/// **`mesh_gradient 1.3.8`** with live color swatches & 1-tap theme apply
/// visible live behind the frosted-glass Hub window.
class StudioMeshShaderPlayground extends StatefulWidget {
  const StudioMeshShaderPlayground({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<StudioMeshShaderPlayground> createState() =>
      _StudioMeshShaderPlaygroundState();
}

class _StudioMeshShaderPlaygroundState
    extends State<StudioMeshShaderPlayground> {
  int _paletteIdx = 0;
  double _speed = 2.0;
  double _frequency = 4.0;
  double _amplitude = 30.0;
  double _grain = 0.08;
  String? _status;

  static const _palettes = <({String name, List<Color> colors})>[
    (
      name: 'Futuristic Ice',
      colors: [
        Color(0xFF38BDF8),
        Color(0xFF1E88FF),
        Color(0xFF7C3AED),
        Color(0xFFEAF2FF),
      ],
    ),
    (
      name: 'Cosmic Neon',
      colors: [
        Color(0xFF0A142D),
        Color(0xFF22D3EE),
        Color(0xFF7C3AED),
        Color(0xFFEC4899),
      ],
    ),
    (
      name: 'Pearl Aurora',
      colors: [
        Color(0xFFC026D3),
        Color(0xFF2563EB),
        Color(0xFF38BDF8),
        Color(0xFFF7F5FF),
      ],
    ),
    (
      name: 'Sunset Flame',
      colors: [
        Color(0xFFF59E0B),
        Color(0xFFEF4444),
        Color(0xFFEC4899),
        Color(0xFF7C3AED),
      ],
    ),
    (
      name: 'Cyber Lime',
      colors: [
        Color(0xFF064E3B),
        Color(0xFF10B981),
        Color(0xFFA3E635),
        Color(0xFF0F172A),
      ],
    ),
  ];

  void _applyPalette(int idx) {
    final pal = _palettes[idx];
    widget.ctrl.editActiveTheme(
      (cur) => cur.copyWith(
        canvasTop: pal.colors[0].toARGB32(),
        accentPrimary: pal.colors[1].toARGB32(),
        accentSecondary: pal.colors[2].toARGB32(),
        canvasBottom: pal.colors[3].toARGB32(),
        topLeftPillColors: [pal.colors[1].toARGB32(), pal.colors[2].toARGB32()],
      ),
    );
    setState(() => _status = '✓ Live applied ${pal.name} behind this window');
  }

  @override
  Widget build(BuildContext context) {
    final pal = _palettes[_paletteIdx];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < _palettes.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: InkWell(
                    key: ValueKey('mesh-palette-$i'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      setState(() => _paletteIdx = i);
                      _applyPalette(i);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _paletteIdx == i
                            ? const Color(0xFF0EA5E9)
                            : const Color(0x991E293B),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _paletteIdx == i
                              ? Colors.white
                              : Colors.white24,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  _palettes[i].colors[1],
                                  _palettes[i].colors[2],
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _palettes[i].name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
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
        const SizedBox(height: 8),
        Expanded(
          child: ClipRRect(
            key: const ValueKey('mesh-live-preview-box'),
            borderRadius: BorderRadius.circular(14),
            child: AnimatedMeshGradient(
              colors: pal.colors,
              options: AnimatedMeshGradientOptions(
                speed: _speed,
                frequency: _frequency,
                amplitude: _amplitude,
                grain: _grain,
              ),
              child: const Center(
                child: Text(
                  'Tap any preset above to apply live',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        _meshSlider(
          'Speed',
          _speed,
          0.5,
          6.0,
          (v) => setState(() => _speed = v),
        ),
        _meshSlider(
          'Freq',
          _frequency,
          1.0,
          10.0,
          (v) => setState(() => _frequency = v),
        ),
        _meshSlider(
          'Amp',
          _amplitude,
          5.0,
          60.0,
          (v) => setState(() => _amplitude = v),
        ),
        _meshSlider(
          'Grain',
          _grain,
          0.0,
          0.5,
          (v) => setState(() => _grain = v),
        ),
        const SizedBox(height: 4),
        InkWell(
          key: const ValueKey('mesh-apply-theme-btn'),
          borderRadius: BorderRadius.circular(10),
          onTap: () => _applyPalette(_paletteIdx),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [pal.colors[1], pal.colors[2]]),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Apply Mesh Colors to Active Theme',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        if (_status != null)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              _status!,
              style: const TextStyle(
                color: Color(0xFF047857),
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }

  Widget _meshSlider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return SizedBox(
      height: 22,
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
              ),
              child: Slider(
                value: value,
                min: min,
                max: max,
                onChanged: onChanged,
              ),
            ),
          ),
          SizedBox(
            width: 34,
            child: Text(
              value.toStringAsFixed(1),
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
