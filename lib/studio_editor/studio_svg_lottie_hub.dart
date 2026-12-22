import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lottie/lottie.dart';

/// Built-in crisp starter vector SVGs (pure geometric vector paths) for instant
/// editing & tinting inside **SVG Vector Studio (`flutter_svg 2.6.0`)**.
const kStudioSvgPresets = <({String name, String svg})>[
  (
    name: 'Shield Bolt',
    svg:
        '<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">'
        '<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1">'
        '<stop offset="0%" stop-color="#38BDF8"/><stop offset="100%" stop-color="#7C3AED"/>'
        '</linearGradient></defs>'
        '<path d="M60 10 L104 26 V60 C104 88 84 106 60 112 C36 106 16 88 16 60 V26 Z" fill="url(#g)"/>'
        '<path d="M66 28 L42 64 H59 L54 92 L78 56 H61 Z" fill="#FFFFFF"/>'
        '</svg>',
  ),
  (
    name: 'Silk Wave',
    svg:
        '<svg viewBox="0 0 240 120" xmlns="http://www.w3.org/2000/svg">'
        '<defs><linearGradient id="w" x1="0" y1="0" x2="1" y2="0">'
        '<stop offset="0%" stop-color="#1E88FF"/><stop offset="50%" stop-color="#7C3AED"/><stop offset="100%" stop-color="#EC4899"/>'
        '</linearGradient></defs>'
        '<path d="M0 70 C50 20, 120 110, 180 55 C210 28, 225 45, 240 40 L240 120 L0 120 Z" fill="url(#w)" opacity="0.88"/>'
        '<path d="M0 88 C60 48, 130 120, 240 72 L240 120 L0 120 Z" fill="#FFFFFF" opacity="0.28"/>'
        '</svg>',
  ),
  (
    name: 'Glow Arch',
    svg:
        '<svg viewBox="0 0 120 140" xmlns="http://www.w3.org/2000/svg">'
        '<path d="M12 128 V60 A48 48 0 0 1 108 60 V128 Z" fill="#FFFFFF" stroke="#0D9488" stroke-width="5"/>'
        '<path d="M14 96 Q42 78 68 96 T106 90 V126 H14 Z" fill="#38BDF8" opacity="0.55"/>'
        '</svg>',
  ),
  (
    name: 'Spark Star',
    svg:
        '<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">'
        '<path d="M60 8 C66 42, 78 54, 112 60 C78 66, 66 78, 60 112 C54 78, 42 66, 8 60 C42 54, 54 42, 60 8 Z" fill="#FACC15"/>'
        '<circle cx="60" cy="60" r="10" fill="#FFFFFF"/>'
        '</svg>',
  ),
  (
    name: 'Trophy Ring',
    svg:
        '<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">'
        '<circle cx="60" cy="60" r="48" fill="none" stroke="#F59E0B" stroke-width="8"/>'
        '<circle cx="60" cy="60" r="36" fill="#FEF3C7" opacity="0.35"/>'
        '<path d="M60 32 L68 50 L88 52 L73 65 L77 84 L60 74 L43 84 L47 65 L32 52 L52 50 Z" fill="#F59E0B"/>'
        '</svg>',
  ),
];

/// Minimal valid offline Lottie JSON animation (pulsing neon ring) so users
/// can verify & preview **`lottie 3.5.1`** instantly with zero internet needed.
const String kBuiltinPulseLottieJson =
    '{"v":"5.7.4","fr":30,"ip":0,"op":60,"w":200,"h":200,"nm":"BADGYM Pulse","ddd":0,"assets":[],"layers":['
    '{"ddd":0,"ind":1,"ty":4,"nm":"Ring","sr":1,"ks":{'
    '"o":{"a":1,"k":[{"t":0,"s":[95]},{"t":30,"s":[40]},{"t":60,"s":[95]}]},'
    '"r":{"a":0,"k":0},'
    '"p":{"a":0,"k":[100,100,0]},'
    '"a":{"a":0,"k":[0,0,0]},'
    '"s":{"a":1,"k":[{"t":0,"s":[60,60,100]},{"t":30,"s":[115,115,100]},{"t":60,"s":[60,60,100]}]}},'
    '"shapes":[{"ty":"el","p":{"a":0,"k":[0,0]},"s":{"a":0,"k":[120,120]},"nm":"Ellipse"},'
    '{"ty":"st","c":{"a":0,"k":[0.22,0.74,0.97,1]},"o":{"a":0,"k":100},"w":{"a":0,"k":12},"nm":"Stroke"},'
    '{"ty":"fl","c":{"a":0,"k":[0.49,0.23,0.93,0.28]},"o":{"a":0,"k":100},"nm":"Fill"}]}]}';

/// Interactive **SVG Vector Studio** powered by `flutter_svg 2.6.0`.
class StudioSvgPreviewPanel extends StatefulWidget {
  const StudioSvgPreviewPanel({super.key});

  @override
  State<StudioSvgPreviewPanel> createState() => _StudioSvgPreviewPanelState();
}

class _StudioSvgPreviewPanelState extends State<StudioSvgPreviewPanel> {
  late final TextEditingController _svgCtrl;
  int _selectedPreset = 0;
  bool _darkBg = true;
  Color? _tint;
  String? _status;

  @override
  void initState() {
    super.initState();
    _svgCtrl = TextEditingController(text: kStudioSvgPresets.first.svg);
  }

  @override
  void dispose() {
    _svgCtrl.dispose();
    super.dispose();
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
              for (var i = 0; i < kStudioSvgPresets.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: _pillChip(
                    key: ValueKey('svg-preset-$i'),
                    label: kStudioSvgPresets[i].name,
                    active: _selectedPreset == i,
                    color: const Color(0xFF0EA5E9),
                    onTap: () => setState(() {
                      _selectedPreset = i;
                      _svgCtrl.text = kStudioSvgPresets[i].svg;
                    }),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          flex: 5,
          child: Container(
            key: const ValueKey('svg-live-preview-box'),
            decoration: BoxDecoration(
              color: _darkBg ? const Color(0xFF071022) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white24),
            ),
            padding: const EdgeInsets.all(10),
            child: Center(
              child: SvgPicture.string(
                _svgCtrl.text,
                fit: BoxFit.contain,
                colorFilter: _tint == null
                    ? null
                    : ColorFilter.mode(_tint!, BlendMode.srcIn),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 5,
          runSpacing: 4,
          children: [
            _pillChip(
              label: _darkBg ? 'BG: Dark' : 'BG: Light',
              active: !_darkBg,
              color: const Color(0xFF64748B),
              onTap: () => setState(() => _darkBg = !_darkBg),
            ),
            for (final c in const <(String, Color?)>[
              ('Original', null),
              ('Cyan', Color(0xFF38BDF8)),
              ('Violet', Color(0xFFA855F7)),
              ('Gold', Color(0xFFFACC15)),
            ])
              _pillChip(
                label: c.$1,
                active: _tint == c.$2,
                color: c.$2 ?? const Color(0xFF10B981),
                onTap: () => setState(() => _tint = c.$2),
              ),
            _pillChip(
              key: const ValueKey('svg-copy-btn'),
              label: 'Copy SVG',
              active: true,
              color: const Color(0xFF6366F1),
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: _svgCtrl.text));
                if (mounted) {
                  setState(() => _status = 'SVG copied to clipboard');
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          flex: 4,
          child: TextField(
            key: const ValueKey('svg-code-input'),
            controller: _svgCtrl,
            expands: true,
            maxLines: null,
            minLines: null,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(
              color: Color(0xFFBAE6FD),
              fontSize: 9.5,
              fontFamily: 'monospace',
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFF071022),
              hintText: 'Paste any <svg>...</svg> markup (Lucide, unDraw, Heroicons)...',
              hintStyle: const TextStyle(color: Colors.white38, fontSize: 9.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Colors.white24),
              ),
            ),
          ),
        ),
        if (_status != null)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              _status!,
              style: const TextStyle(color: Color(0xFF6EE7B7), fontSize: 9.5),
            ),
          ),
      ],
    );
  }
}

/// Interactive **Lottie JSON Vector Motion Studio** powered by `lottie 3.5.1`.
class StudioLottiePreviewPanel extends StatefulWidget {
  const StudioLottiePreviewPanel({super.key});

  @override
  State<StudioLottiePreviewPanel> createState() =>
      _StudioLottiePreviewPanelState();
}

class _StudioLottiePreviewPanelState extends State<StudioLottiePreviewPanel> {
  late final TextEditingController _urlCtrl;
  bool _useNetwork = false;
  bool _repeat = true;
  bool _playing = true;
  double _speed = 1.0;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final offlineBytes = Uint8List.fromList(
      utf8.encode(kBuiltinPulseLottieJson),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('lottie-url-input'),
                controller: _urlCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 10),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'https://.../animation.json (LottieFiles)',
                  hintStyle: const TextStyle(
                    color: Colors.white38,
                    fontSize: 9.5,
                  ),
                  filled: true,
                  fillColor: const Color(0xFF071022),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 5),
            _pillChip(
              key: const ValueKey('lottie-load-url-btn'),
              label: 'Load URL',
              active: _useNetwork,
              color: const Color(0xFF0EA5E9),
              onTap: () {
                if (_urlCtrl.text.trim().isNotEmpty) {
                  setState(() => _useNetwork = true);
                }
              },
            ),
            const SizedBox(width: 4),
            _pillChip(
              label: 'Sample',
              active: !_useNetwork,
              color: const Color(0xFF8B5CF6),
              onTap: () => setState(() => _useNetwork = false),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Container(
            key: const ValueKey('lottie-live-preview-box'),
            decoration: BoxDecoration(
              color: const Color(0xFF071022),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white24),
            ),
            child: Center(
              child: _useNetwork
                  ? Lottie.network(
                      _urlCtrl.text.trim(),
                      animate: _playing,
                      repeat: _repeat,
                      errorBuilder: (_, e, __) => Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          'Could not load Lottie JSON: $e',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFFFCA5A5),
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                    )
                  : Lottie.memory(
                      offlineBytes,
                      animate: _playing,
                      repeat: _repeat,
                      width: 170,
                      height: 170,
                      errorBuilder: (_, e, __) => Text(
                        'Lottie sample error: $e',
                        style: const TextStyle(
                          color: Color(0xFFFCA5A5),
                          fontSize: 10,
                        ),
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            _pillChip(
              label: _playing ? 'Pause' : 'Play',
              active: _playing,
              color: const Color(0xFF10B981),
              onTap: () => setState(() => _playing = !_playing),
            ),
            const SizedBox(width: 5),
            _pillChip(
              label: _repeat ? 'Loop ON' : 'Once',
              active: _repeat,
              color: const Color(0xFF6366F1),
              onTap: () => setState(() => _repeat = !_repeat),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 2,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 5,
                  ),
                ),
                child: Slider(
                  value: _speed,
                  min: 0.25,
                  max: 2.5,
                  onChanged: (v) => setState(() => _speed = v),
                ),
              ),
            ),
            Text(
              '${_speed.toStringAsFixed(1)}x',
              style: const TextStyle(color: Colors.white70, fontSize: 9.5),
            ),
          ],
        ),
        const Text(
          'Powered by lottie 3.5.1 (offline JSON sample active; paste any LottieFiles JSON URL above).',
          style: TextStyle(color: Colors.white54, fontSize: 9),
        ),
      ],
    );
  }
}

Widget _pillChip({
  Key? key,
  required String label,
  required bool active,
  required Color color,
  required VoidCallback onTap,
}) {
  return InkWell(
    key: key,
    borderRadius: BorderRadius.circular(8),
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: active
            ? color.withValues(alpha: 0.30)
            : Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: active ? color : Colors.white24),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}
