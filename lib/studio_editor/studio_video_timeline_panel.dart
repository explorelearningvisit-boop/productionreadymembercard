import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rive/rive.dart' as rive;
import 'package:video_ultra_player/video_ultra_player.dart';

import 'studio_controller.dart';
import 'studio_models.dart';
import 'studio_onnx_ai_engine.dart';

/// Real **`rive-app/rive-flutter`** (`rive: ^0.14.11`, MIT) runtime panel.
/// Lets users pick `.riv` files from `/sdcard/Download/BADGYM_ASSETS_INBOX/` or
/// load any `.riv` URL for interactive state-machine preview.
class StudioRivePanel extends StatefulWidget {
  const StudioRivePanel({super.key});

  @override
  State<StudioRivePanel> createState() => _StudioRivePanelState();
}

class _StudioRivePanelState extends State<StudioRivePanel> {
  final TextEditingController _urlCtrl = TextEditingController();
  rive.FileLoader? _fileLoader;
  bool _riveReady = false;
  String _status =
      'Pick a .riv file from Phone Storage / BADGYM_ASSETS_INBOX or load a URL';

  @override
  void initState() {
    super.initState();
    _initRiveNative();
  }

  Future<void> _initRiveNative() async {
    try {
      await rive.RiveNative.init().timeout(const Duration(seconds: 2));
      if (mounted) setState(() => _riveReady = true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _riveReady = false;
          _status = 'Rive native renderer inactive in headless mode';
        });
      }
    }
  }

  @override
  void dispose() {
    _fileLoader?.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickRivFromStorage() async {
    try {
      File? chosen;
      final inbox = Directory('/sdcard/Download/BADGYM_ASSETS_INBOX');
      if (await inbox.exists()) {
        await for (final ent in inbox.list(
          recursive: true,
          followLinks: false,
        )) {
          if (ent is File && ent.path.toLowerCase().endsWith('.riv')) {
            chosen = ent;
            break;
          }
        }
      }
      if (chosen == null) {
        const channel = MethodChannel('bad_gym/asset_picker');
        final picked = await channel.invokeMethod<String>('pickImage', {
          'folder': 'rive',
        });
        if (picked != null && picked.toLowerCase().endsWith('.riv')) {
          chosen = File(picked);
        }
      }
      if (chosen == null || !mounted) {
        setState(
          () => _status =
              'Drop any .riv file into /sdcard/Download/BADGYM_ASSETS_INBOX/ or load a URL',
        );
        return;
      }
      final bytes = await chosen.readAsBytes();
      final decoded = await rive.File.decode(
        bytes,
        riveFactory: rive.Factory.rive,
      );
      if (!mounted || decoded == null) {
        setState(() => _status = 'Could not decode Rive binary');
        return;
      }
      final nextLoader = rive.FileLoader.fromFile(
        decoded,
        riveFactory: rive.Factory.rive,
      );
      final name = chosen.uri.pathSegments.isEmpty
          ? chosen.path
          : chosen.uri.pathSegments.last;
      setState(() {
        _fileLoader?.dispose();
        _fileLoader = nextLoader;
        _status = '✓ Loaded $name (${bytes.length} B)';
      });
    } catch (e) {
      if (mounted) setState(() => _status = 'Rive load failed: $e');
    }
  }

  void _loadFromUrl() {
    final url = _urlCtrl.text.trim();
    if (url.isEmpty) return;
    if (!_riveReady) {
      setState(() => _status = 'Rive runtime not initialized on this host');
      return;
    }
    final nextLoader = rive.FileLoader.fromUrl(
      url,
      riveFactory: rive.Factory.rive,
    );
    setState(() {
      _fileLoader?.dispose();
      _fileLoader = nextLoader;
      _status = 'Loading $url...';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            InkWell(
              key: const ValueKey('rive-pick-file-btn'),
              borderRadius: BorderRadius.circular(8),
              onTap: _pickRivFromStorage,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Open .riv File',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: TextField(
                controller: _urlCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 10),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  hintText: 'https://.../animation.riv',
                  hintStyle: const TextStyle(
                    color: Colors.white38,
                    fontSize: 9.5,
                  ),
                  filled: true,
                  fillColor: const Color(0x880F172A),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.white24),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 5),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: _loadFromUrl,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Load',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Container(
            key: const ValueKey('rive-stage-container'),
            decoration: BoxDecoration(
              color: const Color(0xFF090F22),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white24),
            ),
            child: _fileLoader == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.animation_rounded,
                            color: _riveReady
                                ? const Color(0xFF38BDF8)
                                : Colors.white38,
                            size: 36,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Rive Runtime Ready (.riv)',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _status,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 9.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : rive.RiveWidgetBuilder(
                    fileLoader: _fileLoader!,
                    builder: (context, state) => switch (state) {
                      rive.RiveLoading() => const Center(
                        child: CircularProgressIndicator(),
                      ),
                      rive.RiveFailed(:final error) => Center(
                        child: Text(
                          'Rive error: $error',
                          style: const TextStyle(
                            color: Color(0xFFFCA5A5),
                            fontSize: 10,
                          ),
                        ),
                      ),
                      rive.RiveLoaded() => rive.RiveWidget(
                        controller: state.controller,
                      ),
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

/// Interactive **Motion Keyframe Timeline + Android Media3 Video Composer**
/// combining widget keyframe tracks (`Pos`, `Scale`, `Rot`, `Opacity`, `Curve`)
/// with **`andrelucassvt/video-ultra-player`** (`video_ultra_player: ^2.4.1`, MIT).
class StudioVideoTimelinePanel extends StatefulWidget {
  const StudioVideoTimelinePanel({super.key, this.ctrl});

  final LayoutDebugController? ctrl;

  @override
  State<StudioVideoTimelinePanel> createState() =>
      _StudioVideoTimelinePanelState();
}

class _StudioVideoTimelinePanelState extends State<StudioVideoTimelinePanel> {
  final NativeTimelinePlayer _videoPlayer = NativeTimelinePlayer();
  StreamSubscription<TimelineExportProgress>? _exportSub;
  int? _textureId;
  bool _playing = false;
  double _playhead = 0.0; // 0.0 .. 1.0 keyframe timeline
  double _keyX = 0;
  double _keyScale = 1.0;
  double _keyRotDeg = 0;
  final double _keyOpacity = 1.0;
  double _exportProgress = 0.0;
  bool _exporting = false;
  String _status = 'Keyframe Timeline & Media3 Video Composer Ready';

  final List<({String name, String path, MediaType type, double sec})> _clips =
      <({String name, String path, MediaType type, double sec})>[];

  @override
  void initState() {
    super.initState();
    try {
      _exportSub = _videoPlayer.exportProgress.listen((p) {
        if (mounted) {
          setState(() => _exportProgress = p.progress);
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _exportSub?.cancel();
    _videoPlayer.dispose();
    super.dispose();
  }

  Future<void> _addMediaClip() async {
    try {
      const channel = MethodChannel('bad_gym/asset_picker');
      final picked = await channel.invokeMethod<String>('pickImage', {
        'folder': 'clips',
      });
      if (picked == null || picked.isEmpty || !mounted) return;
      final low = picked.toLowerCase();
      final isVid =
          low.endsWith('.mp4') || low.endsWith('.mov') || low.endsWith('.webm');
      final name = Uri.file(picked).pathSegments.last;
      setState(() {
        _clips.add((
          name: name,
          path: picked,
          type: isVid ? MediaType.video : MediaType.image,
          sec: isVid ? 5.0 : 3.0,
        ));
      });
      await _reloadNativeTimeline();
    } catch (e) {
      if (mounted) setState(() => _status = 'Add clip error: $e');
    }
  }

  Future<void> _reloadNativeTimeline() async {
    if (_clips.isEmpty) return;
    try {
      final tex = await _videoPlayer.load([
        for (final c in _clips)
          TimelineClip(
            path: c.path,
            type: c.type,
            duration: Duration(milliseconds: (c.sec * 1000).round()),
          ),
      ]);
      if (mounted) {
        setState(() {
          _textureId = tex;
          _status = '✓ Media3 timeline loaded (${_clips.length} clips)';
        });
      }
    } on MissingPluginException {
      if (mounted) {
        setState(
          () => _status = 'Media3 native timeline runs on Android device',
        );
      }
    } catch (e) {
      if (mounted) setState(() => _status = 'Timeline error: $e');
    }
  }

  Future<void> _exportMp4() async {
    if (_clips.isEmpty || _exporting) return;
    setState(() {
      _exporting = true;
      _exportProgress = 0;
      _status = 'Exporting MP4 via Android Media3...';
    });
    try {
      final outPath =
          '/sdcard/Download/BADGYM_ASSETS_INBOX/badgym_timeline_${DateTime.now().millisecondsSinceEpoch}.mp4';
      final saved = await _videoPlayer.exportCurrentTimeline(
        outputPath: outPath,
      );
      if (mounted) {
        setState(() => _status = '✓ Exported: $saved');
      }
    } catch (e) {
      if (mounted) setState(() => _status = 'Export info: $e');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _applyKeyframeToSelectedElement() {
    final c = widget.ctrl;
    final id = c?.selectedId;
    if (c == null || id == null) {
      setState(
        () => _status = 'Select a dashboard card/element to apply keyframes',
      );
      return;
    }
    final ov = c.overrideFor(id);
    c.updateElement(
      id,
      ov.copyWith(
        dx: _keyX * _playhead,
        widthScale: (1.0 + (_keyScale - 1.0) * _playhead).clamp(0.2, 4.0),
        heightScale: (1.0 + (_keyScale - 1.0) * _playhead).clamp(0.2, 4.0),
        opacity: (1.0 + (_keyOpacity - 1.0) * _playhead).clamp(0.05, 1.0),
        animType: DebugAnimType.springPop,
      ),
    );
    setState(
      () =>
          _status = '✓ Keyframe t=${(_playhead * 100).round()}% applied to $id',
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
              _btn(
                '+ Add Video/Image Clip',
                const Color(0xFF2563EB),
                _addMediaClip,
                key: const ValueKey('timeline-add-clip-btn'),
              ),
              const SizedBox(width: 5),
              _btn(
                _playing ? 'Pause' : 'Play',
                const Color(0xFF10B981),
                () async {
                  try {
                    if (_playing) {
                      await _videoPlayer.pause();
                    } else {
                      await _videoPlayer.play();
                    }
                    if (mounted) setState(() => _playing = !_playing);
                  } catch (_) {}
                },
              ),
              const SizedBox(width: 5),
              _btn(
                _exporting
                    ? 'Exporting ${(_exportProgress * 100).round()}%'
                    : 'Export MP4',
                const Color(0xFFEC4899),
                _exportMp4,
              ),
              const SizedBox(width: 5),
              _btn(
                'Apply Keyframe',
                const Color(0xFF8B5CF6),
                _applyKeyframeToSelectedElement,
                key: const ValueKey('timeline-apply-keyframe-btn'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF071127),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white24),
            ),
            padding: const EdgeInsets.all(10),
            child: _textureId != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Texture(textureId: _textureId!),
                  )
                : Center(
                    child: Transform.translate(
                      offset: Offset(_keyX * _playhead * 0.4, 0),
                      child: Transform.scale(
                        scale: 1.0 + (_keyScale - 1.0) * _playhead,
                        child: Transform.rotate(
                          angle: (_keyRotDeg * _playhead) * 3.14159 / 180.0,
                          child: Opacity(
                            opacity: (1.0 + (_keyOpacity - 1.0) * _playhead)
                                .clamp(0.1, 1.0),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF2563EB),
                                    Color(0xFF7C3AED),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.white54),
                              ),
                              child: Text(
                                _clips.isEmpty
                                    ? 'Keyframe Track @ ${(_playhead * 100).round()}%'
                                    : '${_clips.length} Clips Staged',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 5),
        _sliderRow(
          'Playhead',
          _playhead,
          0,
          1,
          (v) => setState(() => _playhead = v),
          '${(_playhead * 100).round()}%',
        ),
        _sliderRow(
          'Pos X',
          _keyX,
          -120,
          120,
          (v) => setState(() => _keyX = v),
          '${_keyX.round()}dp',
        ),
        _sliderRow(
          'Scale',
          _keyScale,
          0.4,
          1.8,
          (v) => setState(() => _keyScale = v),
          '${_keyScale.toStringAsFixed(2)}x',
        ),
        _sliderRow(
          'Rotate',
          _keyRotDeg,
          -180,
          180,
          (v) => setState(() => _keyRotDeg = v),
          '${_keyRotDeg.round()}°',
        ),
        Text(
          _status,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFF6EE7B7),
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _btn(String label, Color c, VoidCallback onTap, {Key? key}) {
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _sliderRow(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
    String suffix,
  ) {
    return SizedBox(
      height: 24,
      child: Row(
        children: [
          SizedBox(
            width: 54,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 9.5),
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2,
                thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: 4.5,
                ),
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
            width: 40,
            child: Text(
              suffix,
              textAlign: TextAlign.right,
              style: const TextStyle(color: Color(0xFFBAE6FD), fontSize: 9.5),
            ),
          ),
        ],
      ),
    );
  }
}

/// On-device **Local AI Model Manager** (`NativeCutout` ML Kit + `EdgeTAM`
/// ONNX + `LaMa` ONNX + `LiteRT` `.tflite`) stored persistently under
/// `/sdcard/Download/BADGYM_ASSETS_INBOX/models/`.
class StudioAiModelsManagerPanel extends StatefulWidget {
  const StudioAiModelsManagerPanel({super.key});

  @override
  State<StudioAiModelsManagerPanel> createState() =>
      _StudioAiModelsManagerPanelState();
}

class _StudioAiModelsManagerPanelState
    extends State<StudioAiModelsManagerPanel> {
  Map<String, ({File? file, int bytes})> _scanned = {};
  bool _nativeCutoutReady = false;
  final Map<String, double> _progress = {};
  String _status =
      'Models saved in /sdcard/Download/BADGYM_ASSETS_INBOX/models/ survive uninstalls';

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final map = await StudioLocalModelManager.scanAll();
    final nc = await NativeCutoutBridge.isAvailable();
    if (!mounted) return;
    setState(() {
      _scanned = map;
      _nativeCutoutReady = nc;
    });
  }

  Future<void> _download(StudioAiModelSpec spec) async {
    setState(() {
      _progress[spec.id] = 0.01;
      _status = 'Downloading ${spec.fileName}...';
    });
    try {
      final f = await StudioLocalModelManager.downloadModel(
        spec,
        onProgress: (rx, total) {
          if (!mounted) return;
          setState(() {
            _progress[spec.id] = total > 0 ? rx / total : 0.3;
            _status =
                'Downloading ${spec.fileName}: ${(rx / (1024 * 1024)).toStringAsFixed(1)} MB';
          });
        },
      );
      _progress.remove(spec.id);
      await _refresh();
      if (mounted) {
        setState(() => _status = '✓ Saved ${f.path}');
      }
    } catch (e) {
      _progress.remove(spec.id);
      if (mounted) {
        setState(() => _status = 'Download failed: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const ValueKey('ai-models-manager-list'),
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: const Color(0xAA0F172A),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: Colors.white24),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'NativeCutout (ML Kit / Apple Vision)',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      _nativeCutoutReady
                          ? '✓ Play Services Model Ready'
                          : 'Tap Prepare to fetch ML Kit model',
                      style: const TextStyle(
                        color: Color(0xFF93C5FD),
                        fontSize: 9.5,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () async {
                  final ok = await NativeCutoutBridge.ensureDownloaded();
                  await _refresh();
                  if (mounted) {
                    setState(
                      () => _status = ok
                          ? '✓ NativeCutout ML Kit model ready'
                          : (NativeCutoutBridge.lastError ?? 'Unavailable'),
                    );
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _nativeCutoutReady
                        ? const Color(0xFF16A34A)
                        : const Color(0xFF2563EB),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _nativeCutoutReady ? 'Ready ✓' : 'Prepare',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        for (final spec in kStudioAiModels) ...[
          Container(
            padding: const EdgeInsets.all(9),
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: const Color(0xAA0F172A),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            spec.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${spec.runtimeKind} · ${spec.approxSizeLabel} · ${spec.license}',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_scanned[spec.id]?.file != null) ...[
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () async {
                          if (spec.id == 'litert_enhance') {
                            final msg =
                                await StudioLocalModelManager.probeLiteRtModel(
                                  _scanned[spec.id]!.file!,
                                );
                            if (mounted) setState(() => _status = msg);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF16A34A),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${((_scanned[spec.id]?.bytes ?? 0) / (1024 * 1024)).toStringAsFixed(1)} MB ✓',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      InkWell(
                        onTap: () async {
                          await StudioLocalModelManager.deleteModel(spec);
                          await _refresh();
                        },
                        child: const Icon(
                          Icons.delete_outline,
                          color: Color(0xFFFCA5A5),
                          size: 18,
                        ),
                      ),
                    ] else if (spec.defaultUrl.isNotEmpty)
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: _progress.containsKey(spec.id)
                            ? null
                            : () => _download(spec),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF7C3AED),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _progress.containsKey(spec.id)
                                ? '${((_progress[spec.id] ?? 0) * 100).round()}%'
                                : 'Download',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                if (_progress.containsKey(spec.id)) ...[
                  const SizedBox(height: 5),
                  LinearProgressIndicator(value: _progress[spec.id]),
                ],
              ],
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            _status,
            style: const TextStyle(
              color: Color(0xFF6EE7B7),
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
