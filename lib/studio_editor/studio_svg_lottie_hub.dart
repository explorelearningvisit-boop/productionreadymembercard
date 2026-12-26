import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:full_svg_flutter/full_svg_flutter.dart'
    as full_svg
    show AnimatedSvgPicture;
import 'package:lottie/lottie.dart';

import 'studio_controller.dart';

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
  (
    name: 'Neon Crown',
    svg:
        '<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">'
        '<defs><linearGradient id="cr" x1="0" y1="0" x2="1" y2="1">'
        '<stop offset="0%" stop-color="#FDE047"/><stop offset="100%" stop-color="#F59E0B"/>'
        '</linearGradient></defs>'
        '<path d="M16 86 L24 36 L48 56 L60 28 L72 56 L96 36 L104 86 Z" fill="url(#cr)" stroke="#FFFBEB" stroke-width="3"/>'
        '<rect x="20" y="90" width="80" height="10" rx="5" fill="#F59E0B"/>'
        '</svg>',
  ),
  (
    name: 'Energy Flame',
    svg:
        '<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">'
        '<defs><linearGradient id="fl" x1="0" y1="1" x2="0" y2="0">'
        '<stop offset="0%" stop-color="#EF4444"/><stop offset="55%" stop-color="#F97316"/><stop offset="100%" stop-color="#FDE047"/>'
        '</linearGradient></defs>'
        '<path d="M62 12 C78 38, 98 50, 96 76 C94 96, 79 110, 60 110 C39 110, 24 95, 26 74 C27 60, 38 48, 44 40 C43 52, 50 58, 52 54 C50 38, 54 24, 62 12 Z" fill="url(#fl)"/>'
        '<path d="M61 54 C70 68, 76 74, 74 86 C72 95, 66 100, 60 100 C51 100, 45 94, 46 84 C47 74, 55 66, 61 54 Z" fill="#FEF08A"/>'
        '</svg>',
  ),
  (
    name: 'Pulse Wave',
    svg:
        '<svg viewBox="0 0 180 100" xmlns="http://www.w3.org/2000/svg">'
        '<rect x="6" y="6" width="168" height="88" rx="22" fill="#0F172A" opacity="0.22" stroke="#38BDF8" stroke-width="3"/>'
        '<polyline points="16,54 44,54 58,24 78,80 96,38 112,62 124,54 164,54" fill="none" stroke="#38BDF8" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>'
        '</svg>',
  ),
  (
    name: 'Diamond Gem',
    svg:
        '<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">'
        '<defs><linearGradient id="dm" x1="0" y1="0" x2="1" y2="1">'
        '<stop offset="0%" stop-color="#67E8F9"/><stop offset="50%" stop-color="#6366F1"/><stop offset="100%" stop-color="#C026D3"/>'
        '</linearGradient></defs>'
        '<polygon points="30,24 90,24 110,50 60,104 10,50" fill="url(#dm)" stroke="#FFFFFF" stroke-width="3"/>'
        '<polyline points="10,50 110,50" stroke="#FFFFFF" stroke-width="2" opacity="0.6"/>'
        '<polygon points="44,24 76,24 60,50" fill="#FFFFFF" opacity="0.35"/>'
        '</svg>',
  ),
  (
    name: 'Halo Badge',
    svg:
        '<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">'
        '<circle cx="60" cy="60" r="46" fill="#10B981" opacity="0.18"/>'
        '<circle cx="60" cy="60" r="34" fill="#10B981" stroke="#ECFDF5" stroke-width="4"/>'
        '<polyline points="44,62 55,73 78,48" fill="none" stroke="#FFFFFF" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>'
        '</svg>',
  ),
];

/// Offline built-in Lottie JSON animation presets so users never need to find
/// or paste a URL just to preview vector motion.
const kStudioLottiePresets = <({String name, String json})>[
  (
    name: 'Pulse Ring',
    json:
        '{"v":"5.7.4","fr":30,"ip":0,"op":60,"w":200,"h":200,"nm":"Pulse Ring","ddd":0,"assets":[],"layers":['
        '{"ddd":0,"ind":1,"ty":4,"nm":"Ring","sr":1,"ks":{'
        '"o":{"a":1,"k":[{"t":0,"s":[95]},{"t":30,"s":[40]},{"t":60,"s":[95]}]},'
        '"r":{"a":0,"k":0},'
        '"p":{"a":0,"k":[100,100,0]},'
        '"a":{"a":0,"k":[0,0,0]},'
        '"s":{"a":1,"k":[{"t":0,"s":[60,60,100]},{"t":30,"s":[115,115,100]},{"t":60,"s":[60,60,100]}]}},'
        '"shapes":[{"ty":"el","p":{"a":0,"k":[0,0]},"s":{"a":0,"k":[120,120]},"nm":"Ellipse"},'
        '{"ty":"st","c":{"a":0,"k":[0.22,0.74,0.97,1]},"o":{"a":0,"k":100},"w":{"a":0,"k":12},"nm":"Stroke"},'
        '{"ty":"fl","c":{"a":0,"k":[0.49,0.23,0.93,0.28]},"o":{"a":0,"k":100},"nm":"Fill"}]}]}',
  ),
  (
    name: 'Glow Orbit',
    json:
        '{"v":"5.7.4","fr":30,"ip":0,"op":60,"w":200,"h":200,"nm":"Glow Orbit","ddd":0,"assets":[],"layers":['
        '{"ddd":0,"ind":1,"ty":4,"nm":"Outer","sr":1,"ks":{'
        '"o":{"a":0,"k":90},"r":{"a":1,"k":[{"t":0,"s":[0]},{"t":60,"s":[360]}]},'
        '"p":{"a":0,"k":[100,100,0]},"a":{"a":0,"k":[0,0,0]},"s":{"a":0,"k":[100,100,100]}},'
        '"shapes":[{"ty":"rc","d":1,"s":{"a":0,"k":[96,96]},"p":{"a":0,"k":[0,0]},"r":{"a":0,"k":28},"nm":"Rect"},'
        '{"ty":"st","c":{"a":0,"k":[0.16,0.85,0.62,1]},"o":{"a":0,"k":100},"w":{"a":0,"k":10},"nm":"Stroke"},'
        '{"ty":"fl","c":{"a":0,"k":[0.14,0.52,0.98,0.22]},"o":{"a":0,"k":100},"nm":"Fill"}]}]}',
  ),
  (
    name: 'Core Beat',
    json:
        '{"v":"5.7.4","fr":30,"ip":0,"op":45,"w":200,"h":200,"nm":"Core Beat","ddd":0,"assets":[],"layers":['
        '{"ddd":0,"ind":1,"ty":4,"nm":"Core","sr":1,"ks":{'
        '"o":{"a":1,"k":[{"t":0,"s":[100]},{"t":22,"s":[70]},{"t":45,"s":[100]}]},'
        '"r":{"a":0,"k":45},'
        '"p":{"a":0,"k":[100,100,0]},"a":{"a":0,"k":[0,0,0]},'
        '"s":{"a":1,"k":[{"t":0,"s":[75,75,100]},{"t":14,"s":[118,118,100]},{"t":28,"s":[82,82,100]},{"t":45,"s":[75,75,100]}]}},'
        '"shapes":[{"ty":"rc","d":1,"s":{"a":0,"k":[84,84]},"p":{"a":0,"k":[0,0]},"r":{"a":0,"k":20},"nm":"Diamond"},'
        '{"ty":"st","c":{"a":0,"k":[0.98,0.75,0.14,1]},"o":{"a":0,"k":100},"w":{"a":0,"k":10},"nm":"Stroke"},'
        '{"ty":"fl","c":{"a":0,"k":[0.93,0.28,0.60,0.35]},"o":{"a":0,"k":100},"nm":"Fill"}]}]}',
  ),
  (
    name: 'Neon Scanner',
    json:
        '{"v":"5.7.4","fr":30,"ip":0,"op":60,"w":200,"h":200,"nm":"Neon Scanner","ddd":0,"assets":[],"layers":['
        '{"ddd":0,"ind":1,"ty":4,"nm":"Bar","sr":1,"ks":{'
        '"o":{"a":1,"k":[{"t":0,"s":[95]},{"t":30,"s":[50]},{"t":60,"s":[95]}]},'
        '"r":{"a":0,"k":0},'
        '"p":{"a":1,"k":[{"t":0,"s":[100,36,0]},{"t":30,"s":[100,164,0]},{"t":60,"s":[100,36,0]}]},'
        '"a":{"a":0,"k":[0,0,0]},"s":{"a":0,"k":[100,100,100]}},'
        '"shapes":[{"ty":"rc","d":1,"s":{"a":0,"k":[150,14]},"p":{"a":0,"k":[0,0]},"r":{"a":0,"k":7},"nm":"Scan"},'
        '{"ty":"fl","c":{"a":0,"k":[0.06,0.72,0.50,0.9]},"o":{"a":0,"k":100},"nm":"Fill"}]}]}',
  ),
  (
    name: 'Spark Burst',
    json:
        '{"v":"5.7.4","fr":30,"ip":0,"op":48,"w":200,"h":200,"nm":"Spark Burst","ddd":0,"assets":[],"layers":['
        '{"ddd":0,"ind":1,"ty":4,"nm":"Star","sr":1,"ks":{'
        '"o":{"a":1,"k":[{"t":0,"s":[100]},{"t":24,"s":[35]},{"t":48,"s":[100]}]},'
        '"r":{"a":1,"k":[{"t":0,"s":[0]},{"t":48,"s":[180]}]},'
        '"p":{"a":0,"k":[100,100,0]},"a":{"a":0,"k":[0,0,0]},'
        '"s":{"a":1,"k":[{"t":0,"s":[55,55,100]},{"t":24,"s":[125,125,100]},{"t":48,"s":[55,55,100]}]}},'
        '"shapes":[{"ty":"sr","sy":1,"pt":{"a":0,"k":8},"p":{"a":0,"k":[0,0]},"r":{"a":0,"k":0},"ir":{"a":0,"k":28},"is":{"a":0,"k":0},"or":{"a":0,"k":72},"os":{"a":0,"k":0},"nm":"Star"},'
        '{"ty":"st","c":{"a":0,"k":[0.98,0.80,0.08,1]},"o":{"a":0,"k":100},"w":{"a":0,"k":6},"nm":"Stroke"},'
        '{"ty":"fl","c":{"a":0,"k":[0.96,0.62,0.04,0.42]},"o":{"a":0,"k":100},"nm":"Fill"}]}]}',
  ),
  (
    name: 'Morph Blob',
    json:
        '{"v":"5.7.4","fr":30,"ip":0,"op":60,"w":200,"h":200,"nm":"Morph Blob","ddd":0,"assets":[],"layers":['
        '{"ddd":0,"ind":1,"ty":4,"nm":"Blob","sr":1,"ks":{'
        '"o":{"a":0,"k":85},'
        '"r":{"a":1,"k":[{"t":0,"s":[0]},{"t":60,"s":[360]}]},'
        '"p":{"a":0,"k":[100,100,0]},"a":{"a":0,"k":[0,0,0]},'
        '"s":{"a":1,"k":[{"t":0,"s":[90,115,100]},{"t":30,"s":[120,82,100]},{"t":60,"s":[90,115,100]}]}},'
        '"shapes":[{"ty":"el","p":{"a":0,"k":[0,0]},"s":{"a":0,"k":[118,96]},"nm":"Oval"},'
        '{"ty":"st","c":{"a":0,"k":[0.66,0.33,0.97,1]},"o":{"a":0,"k":100},"w":{"a":0,"k":8},"nm":"Stroke"},'
        '{"ty":"fl","c":{"a":0,"k":[0.22,0.74,0.97,0.32]},"o":{"a":0,"k":100},"nm":"Fill"}]}]}',
  ),
  (
    name: 'Wave Ribbon',
    json:
        '{"v":"5.7.4","fr":30,"ip":0,"op":60,"w":200,"h":200,"nm":"Wave Ribbon","ddd":0,"assets":[],"layers":['
        '{"ddd":0,"ind":1,"ty":4,"nm":"Ribbon","sr":1,"ks":{'
        '"o":{"a":1,"k":[{"t":0,"s":[80]},{"t":30,"s":[100]},{"t":60,"s":[80]}]},'
        '"r":{"a":1,"k":[{"t":0,"s":[-12]},{"t":30,"s":[12]},{"t":60,"s":[-12]}]},'
        '"p":{"a":0,"k":[100,100,0]},"a":{"a":0,"k":[0,0,0]},"s":{"a":0,"k":[110,90,100]}},'
        '"shapes":[{"ty":"rc","d":1,"s":{"a":0,"k":[150,42]},"p":{"a":0,"k":[0,0]},"r":{"a":0,"k":21},"nm":"Pill"},'
        '{"ty":"st","c":{"a":0,"k":[0.93,0.28,0.60,1]},"o":{"a":0,"k":100},"w":{"a":0,"k":6},"nm":"Stroke"},'
        '{"ty":"fl","c":{"a":0,"k":[0.49,0.23,0.93,0.45]},"o":{"a":0,"k":100},"nm":"Fill"}]}]}',
  ),
  (
    name: 'Spinner Helix',
    json:
        '{"v":"5.7.4","fr":30,"ip":0,"op":50,"w":200,"h":200,"nm":"Spinner Helix","ddd":0,"assets":[],"layers":['
        '{"ddd":0,"ind":1,"ty":4,"nm":"Helix","sr":1,"ks":{'
        '"o":{"a":0,"k":95},'
        '"r":{"a":1,"k":[{"t":0,"s":[0]},{"t":50,"s":[-360]}]},'
        '"p":{"a":0,"k":[100,100,0]},"a":{"a":0,"k":[0,0,0]},"s":{"a":0,"k":[100,100,100]}},'
        '"shapes":[{"ty":"sr","sy":2,"pt":{"a":0,"k":6},"p":{"a":0,"k":[0,0]},"r":{"a":0,"k":0},"ir":{"a":0,"k":26},"is":{"a":0,"k":0},"or":{"a":0,"k":68},"os":{"a":0,"k":0},"nm":"Hex"},'
        '{"ty":"st","c":{"a":0,"k":[0.13,0.83,0.93,1]},"o":{"a":0,"k":100},"w":{"a":0,"k":8},"nm":"Stroke"},'
        '{"ty":"fl","c":{"a":0,"k":[0.06,0.72,0.50,0.22]},"o":{"a":0,"k":100},"nm":"Fill"}]}]}',
  ),
];

/// Backwards-compatible alias for the first built-in Lottie preset.
String get kBuiltinPulseLottieJson => kStudioLottiePresets.first.json;

/// Interactive **SVG Vector Studio** powered by `flutter_svg 2.6.0`.
/// Code editor is cleanly tucked behind a **Code** toggle so non-technical
/// users see a big live visual canvas first.
class StudioSvgPreviewPanel extends StatefulWidget {
  const StudioSvgPreviewPanel({super.key, this.ctrl});

  final LayoutDebugController? ctrl;

  @override
  State<StudioSvgPreviewPanel> createState() => _StudioSvgPreviewPanelState();
}

class _StudioSvgPreviewPanelState extends State<StudioSvgPreviewPanel> {
  late final TextEditingController _svgCtrl;
  int _selectedPreset = 0;
  bool _darkBg = false;
  bool _showCode = false;
  bool _useFullSvg = false;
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
          flex: _showCode ? 5 : 8,
          child: Container(
            key: const ValueKey('svg-live-preview-box'),
            decoration: BoxDecoration(
              color: _darkBg
                  ? const Color(0xCC0F172A)
                  : Colors.white.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white38),
            ),
            padding: const EdgeInsets.all(14),
            child: Center(
              child: _useFullSvg
                  ? full_svg.AnimatedSvgPicture.string(
                      _svgCtrl.text,
                      fit: BoxFit.contain,
                    )
                  : SvgPicture.string(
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
              key: const ValueKey('svg-engine-toggle-btn'),
              label: _useFullSvg ? 'FullSVG SMIL ✓' : 'FullSVG SMIL',
              active: _useFullSvg,
              color: const Color(0xFF7C3AED),
              onTap: () => setState(() => _useFullSvg = !_useFullSvg),
            ),
            _pillChip(
              label: _darkBg ? 'BG: Dark' : 'BG: Light',
              active: !_darkBg,
              color: const Color(0xFF64748B),
              onTap: () => setState(() => _darkBg = !_darkBg),
            ),
            for (final c in const <(String, Color?)>[
              ('Original', null),
              ('Cyan', Color(0xFF0EA5E9)),
              ('Violet', Color(0xFF7C3AED)),
              ('Gold', Color(0xFFF59E0B)),
              ('Rose', Color(0xFFEC4899)),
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
            _pillChip(
              key: const ValueKey('svg-toggle-code-btn'),
              label: _showCode ? 'Hide Code' : 'Code',
              active: _showCode,
              color: const Color(0xFF0F766E),
              onTap: () => setState(() => _showCode = !_showCode),
            ),
            if (widget.ctrl != null)
              _pillChip(
                key: const ValueKey('svg-add-canvas-btn'),
                label: '+ Add to Canvas',
                active: true,
                color: const Color(0xFF22C55E),
                onTap: () {
                  widget.ctrl!.addVectorSvgShape(_svgCtrl.text);
                  if (mounted) {
                    setState(
                      () => _status = '✓ SVG added onto dashboard canvas',
                    );
                  }
                },
              ),
          ],
        ),
        if (_showCode) ...[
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
                fillColor: const Color(0xE0071022),
                hintText: 'Paste any <svg>...</svg> markup...',
                hintStyle: const TextStyle(
                  color: Colors.white38,
                  fontSize: 9.5,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Colors.white24),
                ),
              ),
            ),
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

/// Interactive **Lottie JSON Vector Motion Studio** powered by `lottie 3.5.1`.
/// Offers 3 built-in offline presets first; URL input is tucked behind a
/// clean **URL** toggle for non-technical simplicity.
class StudioLottiePreviewPanel extends StatefulWidget {
  const StudioLottiePreviewPanel({super.key, this.ctrl});

  final LayoutDebugController? ctrl;

  @override
  State<StudioLottiePreviewPanel> createState() =>
      _StudioLottiePreviewPanelState();
}

class _StudioLottiePreviewPanelState extends State<StudioLottiePreviewPanel> {
  late final TextEditingController _urlCtrl;
  int _presetIdx = 0;
  bool _useNetwork = false;
  bool _showUrl = false;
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
      utf8.encode(kStudioLottiePresets[_presetIdx].json),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < kStudioLottiePresets.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: _pillChip(
                    key: ValueKey('lottie-preset-$i'),
                    label: kStudioLottiePresets[i].name,
                    active: !_useNetwork && _presetIdx == i,
                    color: const Color(0xFF7C3AED),
                    onTap: () => setState(() {
                      _useNetwork = false;
                      _presetIdx = i;
                    }),
                  ),
                ),
              _pillChip(
                key: const ValueKey('lottie-toggle-url-btn'),
                label: _showUrl ? 'Hide URL' : 'URL',
                active: _showUrl,
                color: const Color(0xFF0EA5E9),
                onTap: () => setState(() => _showUrl = !_showUrl),
              ),
              if (widget.ctrl != null) ...[
                const SizedBox(width: 5),
                _pillChip(
                  key: const ValueKey('lottie-add-canvas-btn'),
                  label: '+ Add to Canvas',
                  active: true,
                  color: const Color(0xFF22C55E),
                  onTap: () {
                    widget.ctrl!.addLottieShape(
                      kStudioLottiePresets[_presetIdx].json,
                    );
                  },
                ),
              ],
            ],
          ),
        ),
        if (_showUrl) ...[
          const SizedBox(height: 6),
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
                      color: Colors.white54,
                      fontSize: 9.5,
                    ),
                    filled: true,
                    fillColor: const Color(0xCC0F172A),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 5),
              _pillChip(
                key: const ValueKey('lottie-load-url-btn'),
                label: 'Load',
                active: _useNetwork,
                color: const Color(0xFF0EA5E9),
                onTap: () {
                  if (_urlCtrl.text.trim().isNotEmpty) {
                    setState(() => _useNetwork = true);
                  }
                },
              ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        Expanded(
          child: Container(
            key: const ValueKey('lottie-live-preview-box'),
            decoration: BoxDecoration(
              color: const Color(0xB80F172A),
              borderRadius: BorderRadius.circular(14),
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
                      key: ValueKey('lottie-offline-$_presetIdx'),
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
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
      decoration: BoxDecoration(
        color: active ? color.withValues(alpha: 0.85) : const Color(0x991E293B),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: active ? Colors.white : Colors.white24),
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
