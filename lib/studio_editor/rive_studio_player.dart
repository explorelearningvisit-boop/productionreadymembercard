import 'package:flutter/material.dart';
import 'package:rive/rive.dart';

/// Lazy, headless-safe wrapper around **`rive-app/rive-flutter` (`0.14.11`)**.
/// Calls [RiveNative.init] on first use inside `try/catch` so app startup stays
/// instant and widget tests never crash if the native `.so` runtime isn't loaded.
class RiveStudioPlayer extends StatefulWidget {
  const RiveStudioPlayer({
    super.key,
    required this.rivUrl,
    this.fit = Fit.contain,
  });

  final String rivUrl;
  final Fit fit;

  static bool _initAttempted = false;
  static bool _initReady = false;
  static String? lastInitError;

  static Future<bool> ensureInit() async {
    if (_initReady) return true;
    if (_initAttempted && lastInitError != null) return false;
    _initAttempted = true;
    try {
      await RiveNative.init();
      _initReady = true;
      lastInitError = null;
      return true;
    } catch (e) {
      lastInitError = e.toString();
      return false;
    }
  }

  @override
  State<RiveStudioPlayer> createState() => _RiveStudioPlayerState();
}

class _RiveStudioPlayerState extends State<RiveStudioPlayer> {
  FileLoader? _loader;
  bool _initializing = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  @override
  void didUpdateWidget(covariant RiveStudioPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rivUrl != widget.rivUrl) {
      _loader?.dispose();
      _loader = null;
      _boot();
    }
  }

  Future<void> _boot() async {
    setState(() {
      _initializing = true;
      _error = null;
    });
    final ok = await RiveStudioPlayer.ensureInit();
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _initializing = false;
        _error =
            'Rive native engine unavailable here (${RiveStudioPlayer.lastInitError ?? 'unknown'})';
      });
      return;
    }
    try {
      final loader = FileLoader.fromUrl(
        widget.rivUrl,
        riveFactory: Factory.rive,
      );
      setState(() {
        _loader = loader;
        _initializing = false;
      });
    } catch (e) {
      setState(() {
        _initializing = false;
        _error = 'Invalid Rive URL: $e';
      });
    }
  }

  @override
  void dispose() {
    _loader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_initializing) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          color: Color(0xFF38BDF8),
        ),
      );
    }
    if (_error != null || _loader == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Text(
            _error ?? 'Enter a valid .riv animation URL',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 11),
          ),
        ),
      );
    }
    return RiveWidgetBuilder(
      fileLoader: _loader!,
      builder: (context, state) => switch (state) {
        RiveLoading() => const Center(
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: Color(0xFF38BDF8),
          ),
        ),
        RiveFailed() => Center(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'Failed to load .riv: ${state.error}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 10.5),
            ),
          ),
        ),
        RiveLoaded() => RiveWidget(
          controller: state.controller,
          fit: widget.fit,
        ),
      },
    );
  }
}
