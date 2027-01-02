import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_edition.dart';
import '../data/dashboard_campaigns.dart';
import '../data/dashboard_navigation.dart';
import '../data/gym_activity.dart';
import '../data/gym_activity_store.dart';
import '../data/sample_member.dart';
import '../services/ai_alert_service.dart';
import '../services/fleet_sync_service.dart';
import '../studio_editor/features/agent_runtime/agent_live_runtime.dart';
import '../studio_editor/studio_live_fx_renderer.dart';
import '../studio_editor/studio_menu_presets.dart';
import '../theme/member_theme.dart';
import '../widgets/attendance_panel.dart';
import '../widgets/dashboard_primitives.dart';
import '../widgets/layout_debug_inspector.dart';
import '../widgets/member_pass_widgets.dart';
import '../widgets/sponsored_campaign.dart';
import '../widgets/ui_ux_feature_widgets.dart';
import 'activity_center_screen.dart';

class MemberDashboardScreen extends StatefulWidget {
  const MemberDashboardScreen({
    this.member = MemberSample.demo,
    this.autoRotateModules = false,
    this.userEdition = kIsUserEdition,
    super.key,
  });

  final MemberSample member;
  final bool autoRotateModules;
  final bool userEdition;

  @override
  State<MemberDashboardScreen> createState() => _MemberDashboardScreenState();
}

class _MemberDashboardScreenState extends State<MemberDashboardScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late MemberSample _member;
  DashboardModule _activeModule = DashboardModule.body;
  int _selectedSubmenu = 4;
  bool _detailsExpanded = true;
  bool _railAutoHide = false;
  bool _railCollapsed = false;
  int _activityRotationIndex = 0;
  Timer? _activityTimer;
  Timer? _userLocalSyncTimer;
  bool _reduceMotion = false;
  AppLifecycleState _appLifecycleState = AppLifecycleState.resumed;
  late final AnimationController _moduleProgress;

  @override
  void initState() {
    super.initState();
    _member = widget.member;
    // Prototype links (Tap mode): element tapModule -> module navigation.
    LayoutDebugController.instance.onPrototypeNavigate = _navigateToModuleName;
    WidgetsBinding.instance.addObserver(this);
    GymActivityStore.instance.addListener(_handleActivityStoreChanged);
    AiAlertService.instance.addListener(_handleAiAlertsChanged);
    AiAlertService.instance.onOpenDrawerRequested =
        _openNotificationsFromIntent;
    unawaited(AiAlertService.instance.init());
    unawaited(LayoutDebugController.instance.warmFleetSyncDirectory());
    FleetSyncService.instance.resolvePushPayload = (_) =>
        LayoutDebugController.instance.exportLiveSyncPackageJson();
    FleetSyncService.instance.addListener(_handleFleetSyncChanged);
    unawaited(
      FleetSyncService.instance.init(
        isUserEdition: widget.userEdition,
        appVersion: kAppVersion,
        onRemoteSpec: (specJson) {
          LayoutDebugController.instance.refreshUploadedImages();
          LayoutDebugController.instance.importSpecJson(
            specJson,
            restorePages: true,
          );
          LayoutDebugController.instance.savePersisted();
        },
      ),
    );
    if (!widget.userEdition &&
        !Platform.environment.containsKey('FLUTTER_TEST')) {
      unawaited(AgentLiveRuntime.instance.startIfSupported());
    }
    if (widget.userEdition) {
      unawaited(LayoutDebugController.instance.checkLiveSyncFromStudio());
      if (!Platform.environment.containsKey('FLUTTER_TEST')) {
        _userLocalSyncTimer = Timer.periodic(const Duration(seconds: 2), (_) {
          if (mounted && _appLifecycleState == AppLifecycleState.resumed) {
            unawaited(LayoutDebugController.instance.checkLiveSyncFromStudio());
          }
        });
      }
    } else {
      LayoutDebugController.instance.onAutoPushSpec =
          FleetSyncService.instance.scheduleAutoPush;
    }
    // Only ultra-short windows collapse workspace by default; regular phones
    // show the Vertical Rail & Workspace immediately when ad banner is off.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final view = WidgetsBinding.instance.platformDispatcher.views.first;
      final logicalHeight = view.physicalSize.height / view.devicePixelRatio;
      if (logicalHeight < 500) {
        setState(() => _detailsExpanded = false);
      }
    });
    _moduleProgress = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..addStatusListener(_handleModuleCycle);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _syncModuleCycle();
    _restartActivityRotation();
  }

  @override
  void didUpdateWidget(covariant MemberDashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.member != widget.member) {
      _member = widget.member;
    }
    if (oldWidget.autoRotateModules != widget.autoRotateModules) {
      _syncModuleCycle();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appLifecycleState = state;
    if (state == AppLifecycleState.resumed) {
      unawaited(AiAlertService.instance.refresh());
      unawaited(LayoutDebugController.instance.checkLiveSyncFromStudio());
      unawaited(FleetSyncService.instance.pollNow());
    }
    _syncModuleCycle();
    _restartActivityRotation();
  }

  void _syncModuleCycle() {
    if (!mounted) return;
    final shouldRun =
        widget.autoRotateModules &&
        !_reduceMotion &&
        _appLifecycleState == AppLifecycleState.resumed;
    if (!shouldRun) {
      _moduleProgress.stop();
      if (_moduleProgress.value != 0) _moduleProgress.value = 0;
      return;
    }
    if (!_moduleProgress.isAnimating) _moduleProgress.forward(from: 0);
  }

  void _restartModuleCycle() {
    if (widget.autoRotateModules &&
        !_reduceMotion &&
        _appLifecycleState == AppLifecycleState.resumed) {
      _moduleProgress.forward(from: 0);
    }
  }

  void _handleModuleCycle(AnimationStatus status) {
    if (status != AnimationStatus.completed ||
        !mounted ||
        !widget.autoRotateModules ||
        _reduceMotion ||
        _appLifecycleState != AppLifecycleState.resumed) {
      return;
    }
    const modules = DashboardNavigation.modules;
    final currentIndex = modules.indexOf(_activeModule);
    setState(() {
      _activeModule = modules[(currentIndex + 1) % modules.length];
      _selectedSubmenu = 0;
    });
    _moduleProgress.forward(from: 0);
  }

  void _navigateToModuleName(String name) {
    for (final module in DashboardModule.values) {
      if (module.name == name) {
        _selectModule(module);
        return;
      }
    }
  }

  @override
  void dispose() {
    if (identical(
      LayoutDebugController.instance.onPrototypeNavigate,
      _navigateToModuleName,
    )) {
      LayoutDebugController.instance.onPrototypeNavigate = null;
    }
    WidgetsBinding.instance.removeObserver(this);
    GymActivityStore.instance.removeListener(_handleActivityStoreChanged);
    AiAlertService.instance.removeListener(_handleAiAlertsChanged);
    FleetSyncService.instance.removeListener(_handleFleetSyncChanged);
    if (identical(
      LayoutDebugController.instance.onAutoPushSpec,
      FleetSyncService.instance.scheduleAutoPush,
    )) {
      LayoutDebugController.instance.onAutoPushSpec = null;
    }
    if (identical(
      AiAlertService.instance.onOpenDrawerRequested,
      _openNotificationsFromIntent,
    )) {
      AiAlertService.instance.onOpenDrawerRequested = null;
    }
    _activityTimer?.cancel();
    _userLocalSyncTimer?.cancel();
    _moduleProgress.removeStatusListener(_handleModuleCycle);
    _moduleProgress.dispose();
    super.dispose();
  }

  void _handleActivityStoreChanged() {
    if (!mounted) return;
    setState(() => _activityRotationIndex = 0);
    _restartActivityRotation();
  }

  void _handleFleetSyncChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _handleAiAlertsChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _openNotificationsFromIntent() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final palette = MemberPlanPalette.forPlan(_member.plan);
      _showNotificationsSheet(context, palette);
    });
  }

  void _restartActivityRotation() {
    _activityTimer?.cancel();
    final store = GymActivityStore.instance;
    if (!mounted ||
        _reduceMotion ||
        _appLifecycleState != AppLifecycleState.resumed ||
        !store.normalRotationEnabled) {
      return;
    }
    _activityTimer = Timer.periodic(Duration(seconds: store.rotationSeconds), (
      _,
    ) {
      if (!mounted) return;
      setState(() => _activityRotationIndex++);
    });
  }

  void _selectModule(DashboardModule module) {
    HapticFeedback.selectionClick();
    final nextSubmenu = module == DashboardModule.body ? 4 : 0;
    if (_activeModule != module || _selectedSubmenu != nextSubmenu) {
      setState(() {
        _activeModule = module;
        _selectedSubmenu = nextSubmenu;
      });
    }
    _restartModuleCycle();
  }

  void _selectSubmenu(int index) {
    HapticFeedback.selectionClick();
    if (_selectedSubmenu != index || (_railAutoHide && !_railCollapsed)) {
      setState(() {
        _selectedSubmenu = index;
        if (_railAutoHide) _railCollapsed = true;
      });
    }
    _restartModuleCycle();
  }

  void _updateMember(MemberSample updated) {
    setState(() => _member = updated);
  }

  @override
  Widget build(BuildContext context) {
    final palette = MemberPlanPalette.forPlan(_member.plan);
    final appTheme = Theme.of(context);
    final planTheme = appTheme.copyWith(
      colorScheme: appTheme.colorScheme.copyWith(
        primary: palette.accent,
        secondary: palette.railSelected,
      ),
    );

    final dbgCtrl = LayoutDebugController.instance;
    return ListenableBuilder(
      listenable: dbgCtrl,
      builder: (context, _) {
        final activeTheme = dbgCtrl.effectiveDesignTheme;
        final bgCol = dbgCtrl.dashboardBgColor ?? activeTheme.canvasTop;
        final bgColor = Color(bgCol);
        final bgGrad = dbgCtrl.dashboardBgGradient ?? activeTheme.canvasBottom;
        final bgGradient = Color(bgGrad);
        final bgImg = dbgCtrl.dashboardBgImage;
        final hasImg = bgImg != null && bgImg.isNotEmpty;
        // Owner b78: image fit + owner-layer opacity from the background
        // inspector (Global → Canvas mirrors the same controls).
        final bgFit = [
          BoxFit.cover,
          BoxFit.contain,
          BoxFit.fill,
        ][dbgCtrl.dashboardBgFit.clamp(0, 2)];
        final bgOpacity = dbgCtrl.dashboardBgOpacity;
        Color faded(Color c) =>
            bgOpacity >= 0.999 ? c : c.withValues(alpha: c.a * bgOpacity);
        final fontFam = dbgCtrl.dashboardFontFamily ?? activeTheme.fontFamily;
        final resolvedGlobalFont = fontFam == null
            ? null
            : dbgCtrl
                  .resolveDashboardTextStyle(TextStyle(fontFamily: fontFam))
                  .fontFamily;
        final themedData = resolvedGlobalFont == null
            ? planTheme
            : planTheme.copyWith(
                textTheme: planTheme.textTheme.apply(
                  fontFamily: resolvedGlobalFont,
                ),
              );
        final bgOv = dbgCtrl.overrideFor(LayoutDebugController.canvasBgId);
        final veilAlpha = dbgCtrl.backdropVeilOpacity >= 0
            ? dbgCtrl.backdropVeilOpacity.clamp(0.0, 0.95)
            : (hasImg ? 0.0 : 1.0);
        final effectiveWaveH = dbgCtrl.backdropWaveHeight >= 0
            ? dbgCtrl.backdropWaveHeight
            : activeTheme.waveHeightRatio;
        final effectiveSwing = dbgCtrl.backdropCurveSwing < 500
            ? dbgCtrl.backdropCurveSwing
            : activeTheme.curveSwing;
        final effectiveBackdropTheme =
            (effectiveWaveH != activeTheme.waveHeightRatio ||
                effectiveSwing != activeTheme.curveSwing)
            ? activeTheme.copyWith(
                waveHeightRatio: effectiveWaveH,
                curveSwing: effectiveSwing,
              )
            : activeTheme;
        final bgBlurSigma = bgOv.frostBlur > 0.1 ? bgOv.frostBlur : bgOv.blur;
        final frameCol = dbgCtrl.dashboardFrameColor ?? activeTheme.frameColor;
        final isDarkBg = bgColor.computeLuminance() < 0.35;
        final canvasVideo = dbgCtrl
            .overrideFor(LayoutDebugController.canvasBgId)
            .videoOverlayPreset;
        final canvasVideoOp = dbgCtrl
            .overrideFor(LayoutDebugController.canvasBgId)
            .videoOpacity;
        final exportTransparent = dbgCtrl.exportTransparentCanvas;
        return MemberPlanTheme(
          palette: palette,
          child: Theme(
            data: themedData,
            child: AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle(
                statusBarColor: bgColor,
                statusBarIconBrightness: isDarkBg
                    ? Brightness.light
                    : Brightness.dark,
                systemNavigationBarColor: bgColor,
                systemNavigationBarIconBrightness: isDarkBg
                    ? Brightness.light
                    : Brightness.dark,
                systemNavigationBarDividerColor: Color(activeTheme.cardBorder),
              ),
              child: Scaffold(
                backgroundColor: exportTransparent
                    ? Colors.transparent
                    : bgColor,
                body: RepaintBoundary(
                  key: dbgCtrl.fullStageRepaintKey,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: RepaintBoundary(
                          key: dbgCtrl.studioCanvasRepaintKey,
                          child: Stack(
                            children: [
                              if (hasImg && !exportTransparent)
                                Positioned.fill(
                                  child: Opacity(
                                    opacity: bgOpacity,
                                    child: bgBlurSigma > 0.1
                                        ? ImageFiltered(
                                            imageFilter: ui.ImageFilter.blur(
                                              sigmaX: bgBlurSigma,
                                              sigmaY: bgBlurSigma,
                                            ),
                                            child: _DashboardBgImage(
                                              src: bgImg,
                                              fit: bgFit,
                                            ),
                                          )
                                        : _DashboardBgImage(
                                            src: bgImg,
                                            fit: bgFit,
                                          ),
                                  ),
                                ),
                              ...dbgCtrl.buildExtraImageLayers(
                                LayoutDebugController.canvasBgId,
                                aboveContent: false,
                              ),
                              if (canvasVideo != null &&
                                  canvasVideo.isNotEmpty &&
                                  !exportTransparent)
                                Positioned.fill(
                                  child: StudioVideoLoopOverlay(
                                    preset: canvasVideo,
                                    opacity: canvasVideoOp,
                                  ),
                                ),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  border: frameCol != null && !exportTransparent
                                      ? Border.all(
                                          color: Color(frameCol),
                                          width: 1.8,
                                        )
                                      : null,
                                  gradient:
                                      (!exportTransparent &&
                                          (!hasImg || veilAlpha > 0.01))
                                      ? LinearGradient(
                                          colors: [
                                            faded(
                                              bgColor.withValues(
                                                alpha: hasImg
                                                    ? (bgColor.a * veilAlpha)
                                                    : bgColor.a,
                                              ),
                                            ),
                                            faded(
                                              bgGradient.withValues(
                                                alpha: hasImg
                                                    ? (bgGradient.a * veilAlpha)
                                                    : bgGradient.a,
                                              ),
                                            ),
                                          ],
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                        )
                                      : null,
                                ),
                                child: Stack(
                                  children: [
                                    if (!exportTransparent &&
                                        dbgCtrl.backdropWavesVisible &&
                                        dbgCtrl.backdropWaveOpacity > 0.01)
                                      Positioned.fill(
                                        child: IgnorePointer(
                                          child: Opacity(
                                            opacity:
                                                dbgCtrl.backdropWaveOpacity,
                                            child: CustomPaint(
                                              painter: PosterBackdropPainter(
                                                theme: effectiveBackdropTheme,
                                                showCloudScallop:
                                                    dbgCtrl.uiCloudScallop,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    StudioCanvasShaderLayer(
                                      presetIndex:
                                          dbgCtrl.canvasShaderPresetIndex,
                                      opacity: dbgCtrl.canvasShaderOpacity,
                                      theme: activeTheme,
                                    ),
                                    if (bgOv.mosaicTiles && !exportTransparent)
                                      Positioned.fill(
                                        child: IgnorePointer(
                                          child: CustomPaint(
                                            painter:
                                                StudioRuntimeMosaicOverlayPainter(
                                                  tileW: bgOv.mosaicTileW,
                                                  tileH: bgOv.mosaicTileH,
                                                  gap: bgOv.mosaicGap,
                                                  cornerRadius:
                                                      bgOv.mosaicCornerRadius,
                                                  glow: bgOv.mosaicGlow,
                                                  paletteIndex:
                                                      bgOv.mosaicPaletteIndex,
                                                  tintTop:
                                                      bgOv.bgColorValue != null
                                                      ? Color(
                                                          bgOv.bgColorValue!,
                                                        )
                                                      : null,
                                                  tintBot:
                                                      bgOv.bgGradientValue !=
                                                          null
                                                      ? Color(
                                                          bgOv.bgGradientValue!,
                                                        )
                                                      : null,
                                                ),
                                          ),
                                        ),
                                      ),
                                    if (bgOv.surfacePatternType > 0 &&
                                        !exportTransparent)
                                      Positioned.fill(
                                        child: IgnorePointer(
                                          child: CustomPaint(
                                            painter: StudioPatternOverlayPainter(
                                              patternType:
                                                  bgOv.surfacePatternType,
                                              patternScale: bgOv.patternScale,
                                              intensity: bgOv.patternIntensity,
                                              accentColor:
                                                  bgOv.patternAccentColorValue !=
                                                      null
                                                  ? Color(
                                                      bgOv.patternAccentColorValue!,
                                                    )
                                                  : null,
                                              tintTop: bgOv.bgColorValue != null
                                                  ? Color(bgOv.bgColorValue!)
                                                  : Color(
                                                      activeTheme.canvasTop,
                                                    ),
                                              tintBot:
                                                  bgOv.bgGradientValue != null
                                                  ? Color(bgOv.bgGradientValue!)
                                                  : Color(
                                                      activeTheme.canvasBottom,
                                                    ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    if (bgOv.dividerShapeIndex > 0 &&
                                        !exportTransparent)
                                      Positioned.fill(
                                        child: IgnorePointer(
                                          child: CustomPaint(
                                            painter:
                                                StudioSectionDividerPainter(
                                                  dividerIndex:
                                                      bgOv.dividerShapeIndex,
                                                  edge: bgOv.dividerEdge,
                                                  bandHeight:
                                                      (bgOv.dividerHeight * 1.8)
                                                          .clamp(16.0, 96.0),
                                                  color: Color(
                                                    bgOv.dividerColorValue ??
                                                        activeTheme
                                                            .bottomWaveColor ??
                                                        activeTheme
                                                            .accentPrimary,
                                                  ),
                                                ),
                                          ),
                                        ),
                                      ),
                                    // Clean pure reference backdrop — AuroraBackdrop removed.
                                    if (dbgCtrl.spotlightEnabled)
                                      Positioned.fill(
                                        key: const ValueKey(
                                          'canvas-radial-spotlight',
                                        ),
                                        child: IgnorePointer(
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              gradient: RadialGradient(
                                                center: Alignment(
                                                  dbgCtrl.spotlightX * 2 - 1,
                                                  dbgCtrl.spotlightY * 2 - 1,
                                                ),
                                                radius: dbgCtrl.spotlightRadius
                                                    .clamp(0.2, 1.4),
                                                colors: [
                                                  Color(
                                                    dbgCtrl.spotlightColor,
                                                  ).withValues(
                                                    alpha: dbgCtrl
                                                        .spotlightOpacity
                                                        .clamp(0.05, 0.95),
                                                  ),
                                                  Colors.transparent,
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    for (final backShape
                                        in dbgCtrl.shapes.where(
                                          (s) => !s.hidden && s.zLayer < 0,
                                        ))
                                      Positioned(
                                        key: ValueKey(
                                          'back-shape-${backShape.id}',
                                        ),
                                        left: backShape.x,
                                        top: backShape.y,
                                        child: IgnorePointer(
                                          ignoring:
                                              !dbgCtrl.enabled ||
                                              backShape.locked,
                                          child: buildStudioBackShapeLayer(
                                            backShape,
                                            interactive: dbgCtrl.enabled,
                                          ),
                                        ),
                                      ),
                                    if (dbgCtrl.uiMintLeaves) ...[
                                      Positioned(
                                        left: -12,
                                        bottom: -10,
                                        width: 74,
                                        height: 68,
                                        child: IgnorePointer(
                                          ignoring: !dbgCtrl.enabled,
                                          child: DebugBoundsTag(
                                            label: 'FooterLeaves:L',
                                            isGraphic: true,
                                            color: const Color(0xFF10B981),
                                            child: dbgCtrl.buildResolvedImage(
                                              'FooterLeaves:L',
                                              'assets/material_pack/inbox/PulseVault/corner_leaves_3d_cutout.png',
                                              fit: BoxFit.contain,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        right: -12,
                                        bottom: -10,
                                        width: 74,
                                        height: 68,
                                        child: IgnorePointer(
                                          ignoring: !dbgCtrl.enabled,
                                          child: DebugBoundsTag(
                                            label: 'FooterLeaves:R',
                                            isGraphic: true,
                                            color: const Color(0xFF10B981),
                                            child: Transform.flip(
                                              flipX: true,
                                              child: dbgCtrl.buildResolvedImage(
                                                'FooterLeaves:R',
                                                'assets/material_pack/inbox/PulseVault/corner_leaves_3d_cutout.png',
                                                fit: BoxFit.contain,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                    // Clean canvas corner — hardcoded purple glow orb removed.
                                    StudioZoomCanvas(
                                      child: SafeArea(
                                        child: ListenableBuilder(
                                          listenable:
                                              LayoutDebugController.instance,
                                          builder: (context, _) {
                                            final dbg =
                                                LayoutDebugController.instance;
                                            final sysScale =
                                                MediaQuery.textScalerOf(
                                                  context,
                                                ).scale(1.0);
                                            final effScale =
                                                (sysScale * dbg.fontScale)
                                                    .clamp(0.85, 1.35);
                                            return MediaQuery(
                                              data: MediaQuery.of(context)
                                                  .copyWith(
                                                    textScaler:
                                                        TextScaler.linear(
                                                          effScale,
                                                        ),
                                                  ),
                                              child: LayoutBuilder(
                                                builder: (context, bounds) {
                                                  final compact =
                                                      bounds.maxHeight <= 650;
                                                  final heightProgress =
                                                      ((bounds.maxHeight -
                                                                  560.0) /
                                                              220.0)
                                                          .clamp(0.0, 1.0);
                                                  // Slim symbol rail leaves the dashboard workspace
                                                  // the width it needs on phone layouts.
                                                  final baseRailWidth =
                                                      _railCollapsed
                                                      ? 22.0
                                                      : (bounds.maxWidth < 380
                                                            ? 32.0
                                                            : 34.0);
                                                  final railWidth =
                                                      (baseRailWidth +
                                                              (_railCollapsed
                                                                  ? 0.0
                                                                  : dbg.railWidthDelta))
                                                          .clamp(22.0, 92.0);

                                                  final horizPad =
                                                      bounds.maxWidth < 340
                                                      ? 5.0
                                                      : 7.0;

                                                  return Align(
                                                    alignment:
                                                        Alignment.topCenter,
                                                    child: ConstrainedBox(
                                                      constraints: BoxConstraints(
                                                        maxWidth:
                                                            dbg.enabled &&
                                                                dbg.previewWidth >
                                                                    0
                                                            ? dbg.previewWidth
                                                            : 420,
                                                      ),
                                                      child: Container(
                                                        key: const ValueKey(
                                                          'dashboard-shell',
                                                        ),
                                                        padding:
                                                            EdgeInsets.fromLTRB(
                                                              horizPad,
                                                              compact ? 3 : 5,
                                                              horizPad,
                                                              compact ? 3 : 5,
                                                            ),
                                                        child:
                                                            _buildDashboardHome(
                                                              compact: compact,
                                                              heightProgress:
                                                                  heightProgress,
                                                              railWidth:
                                                                  railWidth,
                                                              palette: palette,
                                                            ),
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (!widget.userEdition)
                        const Positioned.fill(
                          child: SafeArea(child: DebugInspectorOverlay()),
                        )
                      else
                        const Positioned.fill(
                          child: SafeArea(
                            child: IgnorePointer(
                              child: Stack(
                                fit: StackFit.expand,
                                children: [StudioRuntimeFrontShapesOverlay()],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDashboardHome({
    required bool compact,
    required double heightProgress,
    required double railWidth,
    required MemberPlanPalette palette,
  }) {
    final store = GymActivityStore.instance;
    return AnimatedBuilder(
      key: const ValueKey('tab-view-dashboard'),
      animation: store,
      builder: (context, _) {
        final priorityEvent = store.activePriorityIncident == null
            ? null
            : store.featuredEventForMember(
                _member.memberId,
                rotationIndex: _activityRotationIndex,
              );
        final priority = priorityEvent?.priority ?? ActivityPriority.normal;
        final urgent =
            priority == ActivityPriority.critical ||
            priority == ActivityPriority.high;
        final activeVisit = store.currentVisitFor(_member.memberId);
        final visitCheckIn =
            activeVisit != null && activeVisit.events.isNotEmpty
            ? activeVisit.events.first
            : null;
        final event = priorityEvent ?? visitCheckIn;
        final isCheckOut = urgent
            ? false
            : _member.activityLabel.toLowerCase().contains('out');
        final activityTitle = urgent
            ? priorityEvent!.title
            : _member.activityLabel;
        final activityTime = urgent && event != null
            ? formatActivityTime(event.occurredAt)
            : _member.activityTime;
        final freezeTitle = urgent
            ? priorityEvent!.contextTitle
            : _member.freezeTitle;
        final freezeDateRange = urgent
            ? priorityEvent!.contextDetail
            : _member.freezeDateRange;
        final freezeDaysLeft = urgent ? 'VIEW ALERT' : _member.freezeDaysLeft;

        return LayoutBuilder(
          builder: (context, homeBox) {
            final dbg = LayoutDebugController.instance;
            final availH = homeBox.maxHeight;
            final t = ((availH - 550.0) / 195.0).clamp(0.0, 1.0);
            final tightHome = compact || availH < 690;
            final ultraTight = availH < 630;
            final baseProfileH = ultraTight
                ? 104.0
                : (116.0 + 22.0 * t).clamp(116.0, 138.0);
            const useCompositeActivityShell = false;
            const collapsedBoost = 0.0;
            final profileH =
                (baseProfileH +
                        (tightHome ? 0.0 : 2.0 * t) +
                        dbg.topStripHeightDelta +
                        collapsedBoost * (34.0 + 26.0 * t))
                    .clamp(94.0, 215.0);
            final paymentH =
                ((ultraTight ? 40.0 : 45.0 + 9.0 * t).clamp(40.0, 54.0) +
                        dbg.paymentHeightDelta +
                        collapsedBoost * (8.0 + 6.0 * t))
                    .clamp(36.0, 92.0);
            const innerGap = 2.0;
            const sectionGap = 2.0;
            final tileW = (homeBox.maxWidth - 28.0) / 4.0;
            final kpiMaxH = (tileW * 2.24).clamp(124.0, 190.0);
            final kpiH =
                ((ultraTight ? 112.0 : 142.0 + 36.0 * t).clamp(112.0, 180.0) +
                        dbg.kpiHeightDelta +
                        collapsedBoost * (64.0 + 56.0 * t))
                    .clamp(104.0, kpiMaxH);
            final promoH = (ultraTight ? 46.0 : (54.0 + 12.0 * t)).clamp(
              44.0,
              68.0,
            );

            return Column(
              children: [
                Column(
                  key: const ValueKey('dashboard-top'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Studio-selectable main component: the champagne-gold
                    // frame owns the whole top summary, so selecting and
                    // moving PassFrame carries CheckIn/Freeze, identity,
                    // promo and progress as nested children.
                    DebugBoundsTag(
                      label: 'PassFrame',
                      radius: 21,
                      borderWidth: 2.5,
                      color: const Color(0xFFE3B341),
                      child: GoldMemberPassFrame(
                        compact: tightHome,
                        showTopUpdatesPill: false,
                        showTopMemberPassPill: false,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              height: profileH,
                              child: MemberIdentityCard(
                                compact: tightHome,
                                member: AiAlertService.instance.unreadCount > 0
                                    ? _member.copyWith(
                                        updatesCount:
                                            _member.updatesCount +
                                            AiAlertService.instance.unreadCount,
                                      )
                                    : _member,
                                palette: palette,
                                onTapProfile: () => _showMemberProfile(context),
                                onTapPassTag: () =>
                                    _showMemberPassSheet(context, palette),
                                onTapUpdates: () =>
                                    _showNotificationsSheet(context, palette),
                                activityTitle: activityTitle,
                                activityTime: activityTime,
                                streakText: _member.streakText,
                                freezeTitle: freezeTitle,
                                freezeSubtitle: _member.freezeSubtitle,
                                freezeDateRange: freezeDateRange,
                                freezeDaysLeft: freezeDaysLeft,
                                isCheckOut: isCheckOut,
                                isUrgentAlert: urgent,
                                useCompositeActivityShell:
                                    useCompositeActivityShell,
                                onTapActivity: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => ActivityCenterScreen(
                                        member: _member,
                                        initialTabIndex: urgent ? 2 : 0,
                                      ),
                                    ),
                                  );
                                },
                                onTapFreeze: () {
                                  if (urgent) {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => ActivityCenterScreen(
                                          member: _member,
                                          initialTabIndex: 2,
                                        ),
                                      ),
                                    );
                                  } else {
                                    _showFreezeDetails(context);
                                  }
                                },
                              ),
                            ),
                            SizedBox(height: innerGap),
                            SizedBox(
                              height: paymentH,
                              child: PaymentShakerPromoBanner(
                                compact: tightHome,
                                member: _member,
                                onTapPayment: () =>
                                    _selectModule(DashboardModule.payment),
                                onTapPromo: () =>
                                    _selectModule(DashboardModule.payment),
                              ),
                            ),
                            SizedBox(height: innerGap),
                            MembershipProgressCard(
                              compact: tightHome,
                              member: _member,
                              palette: palette,
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: sectionGap),
                    SizedBox(
                      height: kpiH,
                      // Owner b84: all four KPI cards now live inside ONE
                      // selectable parent. Select `KPIStats` and drag it —
                      // Attendance, Workout, Payment and Body move as a
                      // single component; their own tags stay editable.
                      child: DebugBoundsTag(
                        label: 'KPIStats',
                        radius: 12,
                        color: const Color(0xFF38BDF8),
                        child: _buildKpiRow(
                          compact: tightHome,
                          palette: palette,
                        ),
                      ),
                    ),
                    if (dbg.uiDiagonalMarquee) ...[
                      SizedBox(height: sectionGap),
                      DiagonalMarqueeStrip(
                        accentColor: Color(
                          dbg.effectiveDesignTheme.accentPrimary,
                        ),
                        compact: tightHome,
                      ),
                    ],
                    if (dbg.showBottomPromoBanner) ...[
                      SizedBox(height: sectionGap),
                      SizedBox(
                        height: promoH,
                        child: WheyCarouselPromoBanner(
                          compact: tightHome,
                          slides: DashboardCampaigns.bottomPromoSlides,
                          onTapSlide: (slide) => CampaignPreviewSheet.show(
                            context,
                            slide.campaign,
                            accent: slide.campaign.surface,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: sectionGap),
                if (_detailsExpanded)
                  Expanded(child: _expandedWorkspace(railWidth: railWidth)),
                if (widget.userEdition ||
                    (dbg.uiAuraPearlMode && !dbg.enabled)) ...[
                  const SizedBox(height: 3),
                  _buildUnifiedFooterDock(dbg, tightHome, palette),
                ],
                if (!_detailsExpanded)
                  Align(
                    alignment: Alignment.topCenter,
                    child: Semantics(
                      label: 'Show workspace',
                      button: true,
                      child: InkWell(
                        key: const ValueKey('details-workspace-toggle'),
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => setState(() => _detailsExpanded = true),
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF00E676),
                                    Color(0xFF00C853),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF0A6E1A),
                                  width: 1.2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x3300C853),
                                    blurRadius: 12,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: Color(0xFFFFFFFF),
                                size: 24,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildKpiRow({
    required bool compact,
    required MemberPlanPalette palette,
  }) {
    final paymentIsDue =
        (double.tryParse(
              _member.paymentDue.replaceAll(RegExp(r'[^0-9.]'), ''),
            ) ??
            1) >
        0;
    final dbg = LayoutDebugController.instance;
    final rowContent = Row(
      children: [
        Expanded(
          child: DashboardMetricTile(
            key: const ValueKey('metric-attendance'),
            label: 'Attendance',
            displayLabel: 'Attendance',
            headerIcon: Icons.calendar_month_rounded,
            headerIconColor: const Color(0xFFE11D48),
            compact: compact,
            value: _member.attendance,
            trend: _member.attendanceTrend,
            trendColor: const Color(0xFF046C4E),
            trendPillColor: const Color(0x2800B96B),
            valueColor: const Color(0xFF1D0F3D),
            labelColor: const Color(0xFF1D0F3D),
            note: 'Protein',
            color: const Color(0xFFE85D93),
            gradientColors: const [
              Color(0xFFFBCFE8),
              Color(0xFFFFF1F6),
              Color(0xFFF9D5E5),
            ],
            asset:
                'assets/material_pack/inbox/PulseVault/attendance_sneakers_3d_cutout.png',
            campaign: DashboardCampaigns.protinexAttendance,
            selectionColor: const Color(0xFF7028D9),
            selected: _activeModule == DashboardModule.attendance,
            onTap: () => _selectModule(DashboardModule.attendance),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: DashboardMetricTile(
            key: const ValueKey('metric-workout'),
            label: 'Workout',
            displayLabel: 'Workout',
            headerIcon: Icons.fitness_center_rounded,
            headerIconColor: const Color(0xFF2563EB),
            compact: compact,
            value: _member.workout,
            trend: _member.workoutTrend,
            trendColor: const Color(0xFF046C4E),
            trendPillColor: const Color(0x2800B96B),
            valueColor: const Color(0xFF1D0F3D),
            labelColor: const Color(0xFF1D0F3D),
            note: 'Creatine',
            color: const Color(0xFF257EE8),
            gradientColors: const [
              Color(0xFFBAE6FD),
              Color(0xFFEFF8FF),
              Color(0xFFD0E8FE),
            ],
            asset:
                'assets/material_pack/inbox/PulseVault/dumbbell_3d_cutout.png',
            campaign: DashboardCampaigns.creatineWorkout,
            selectionColor: const Color(0xFF7028D9),
            selected: _activeModule == DashboardModule.workout,
            onTap: () => _selectModule(DashboardModule.workout),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: DashboardMetricTile(
            key: const ValueKey('metric-payment'),
            label: 'Payment',
            displayLabel: 'Payment',
            headerIcon: Icons.account_balance_wallet_rounded,
            headerIconColor: const Color(0xFFD97706),
            compact: compact,
            value: paymentIsDue ? _member.paymentDue : 'Paid',
            valueSuffix: paymentIsDue ? 'Due' : null,
            trend: paymentIsDue ? 'SBI • 5% OFF' : 'Paid',
            trendColor: paymentIsDue
                ? const Color(0xFF0F296B)
                : const Color(0xFF064E3B),
            trendPillColor: paymentIsDue
                ? const Color(0xFFE0EDFF)
                : const Color(0xFFD1FAE5),
            note: 'SBI Card',
            gradientColors: const [
              Color(0xFFFDE68A),
              Color(0xFFFFFDF0),
              Color(0xFFFDE29B),
            ],
            // Contrast >=4.5:1 on every gold gradient stop (FDE68A/FFFDF0/
            // FDE29B) for the small PayKPI:Val + PayKPI:Due text.
            valueColor: paymentIsDue
                ? const Color(0xFFA50E2E)
                : const Color(0xFF0A6B38),
            labelColor: const Color(0xFF1D0F3D),
            color: const Color(0xFFF1AF19),
            asset:
                'assets/material_pack/inbox/PulseVault/11_sbi_payment_card_cutout.png',
            campaign: DashboardCampaigns.sbiPayment,
            selectionColor: const Color(0xFF7028D9),
            selected: _activeModule == DashboardModule.payment,
            onTap: () => _selectModule(DashboardModule.payment),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: DashboardMetricTile(
            key: const ValueKey('metric-body'),
            label: 'Body',
            displayLabel: 'Body',
            headerIcon: Icons.accessibility_new_rounded,
            headerIconColor: const Color(0xFF16A34A),
            compact: compact,
            value: _member.bodyWeight,
            trend: _member.bodyTrend,
            trendColor: const Color(0xFF064E3B),
            trendPillColor: const Color(0xFFD1FAE5),
            valueColor: const Color(0xFF1D0F3D),
            labelColor: const Color(0xFF1D0F3D),
            note: 'Fat Loss',
            color: const Color(0xFF4CA822),
            gradientColors: const [
              Color(0xFFBBF7D0),
              Color(0xFFF0FDF4),
              Color(0xFFC7F5D6),
            ],
            asset:
                'assets/material_pack/inbox/PulseVault/body_torso_front_3d_cutout.png',
            campaign: DashboardCampaigns.fatLossBody,
            selectionColor: const Color(0xFF7028D9),
            selected: _activeModule == DashboardModule.body,
            onTap: () => _selectModule(DashboardModule.body),
          ),
        ),
      ],
    );
    final isMasterPurple =
        dbg.effectiveDesignTheme.styleKind == PosterStyleKind.purelyClean;
    final isDarkKpi = dbg.effectiveDesignTheme.isDarkKpiCard;
    final stageOv = dbg.overrideFor('KPIStats:StageBg');
    final showStageContainer =
        (dbg.uiAdvertiserStage && !isDarkKpi && !stageOv.hidden) ||
        stageOv.bgColorValue != null ||
        stageOv.bgImageSource != null ||
        stageOv.extraImages.isNotEmpty;
    final stageRadius = stageOv.borderRadius ?? 17.0;
    final stageAlpha = dbg.surfaceAlphaFor(
      'KPIStats:StageBg',
      baseAlpha: stageOv.bgColorValue != null ? 0.90 : 1.0,
    );
    Widget kpiStageBody = rowContent;
    if (showStageContainer && !stageOv.hidden) {
      final topClr = stageOv.bgColorValue != null
          ? Color(stageOv.bgColorValue!).withValues(alpha: stageAlpha)
          : isMasterPurple
          ? Color(
              0x24FFFFFF,
            ).withValues(alpha: (0.14 * stageAlpha).clamp(0.0, 1.0))
          : const Color(0xFFF8FAFC).withValues(alpha: stageAlpha);
      final botClr = stageOv.bgGradientValue != null
          ? Color(stageOv.bgGradientValue!).withValues(alpha: stageAlpha)
          : stageOv.bgColorValue != null
          ? Color(stageOv.bgColorValue!).withValues(alpha: stageAlpha)
          : isMasterPurple
          ? const Color(0x14E9D7FF)
          : const Color(0xFFF1F5F9).withValues(alpha: stageAlpha);
      final borderClr = stageOv.borderColorValue != null
          ? Color(stageOv.borderColorValue!)
          : isMasterPurple
          ? const Color(0x44E9D7FF)
          : const Color(0xFFD4AF37).withValues(alpha: 0.45);
      Widget stageBox = Container(
        key: const ValueKey('kpi-advertiser-stage'),
        padding: EdgeInsets.all(
          (isMasterPurple ? 1.5 : 3.0) + stageOv.paddingDelta,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [topClr, botClr],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(stageRadius),
          border: Border.all(
            color: borderClr,
            width: stageOv.borderWidth ?? 1.0,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x140F172A),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            dbg.buildBgLayer('KPIStats:StageBg', radius: stageRadius),
            ...dbg.buildExtraImageLayers(
              'KPIStats:StageBg',
              aboveContent: false,
              radius: stageRadius,
            ),
            rowContent,
            ...dbg.buildExtraImageLayers(
              'KPIStats:StageBg',
              aboveContent: true,
              radius: stageRadius,
            ),
          ],
        ),
      );
      if (stageOv.frostBlur > 0.1) {
        stageBox = ClipRRect(
          borderRadius: BorderRadius.circular(stageRadius),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(
              sigmaX: stageOv.frostBlur,
              sigmaY: stageOv.frostBlur,
            ),
            child: stageBox,
          ),
        );
      }
      kpiStageBody = DebugBoundsTag(
        label: 'KPIStats:StageBg',
        radius: stageRadius,
        color: const Color(0xFF0EA5E9),
        child: stageBox,
      );
    } else if (!stageOv.hidden) {
      kpiStageBody = DebugBoundsTag(
        label: 'KPIStats:StageBg',
        radius: stageRadius,
        color: const Color(0xFF0EA5E9),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            dbg.buildBgLayer('KPIStats:StageBg', radius: stageRadius),
            rowContent,
          ],
        ),
      );
    }
    return Column(
      children: [
        Expanded(child: kpiStageBody),
        if (widget.autoRotateModules) ...[
          const SizedBox(height: 3),
          AnimatedBuilder(
            animation: _moduleProgress,
            builder: (context, _) => ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                key: const ValueKey('module-cycle-progress'),
                value: _reduceMotion ? 0 : _moduleProgress.value,
                minHeight: 2,
                backgroundColor: MemberTheme.glassEdge.withOpacity(0.7),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  MemberTheme.emerald,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPlanTierPill(String planName, {VoidCallback? onAfterSelect}) {
    final tierPalette = MemberPlanPalette.forPlan(planName);
    final selected = _member.plan == planName;
    return InkWell(
      key: ValueKey('profile-plan-$planName'),
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        HapticFeedback.selectionClick();
        _updateMember(_member.copyWith(plan: planName));
        onAfterSelect?.call();
      },
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  colors: tierPalette.planBadgeGradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : const LinearGradient(
                  colors: [Color(0xFFEEF3F8), Color(0xFFE3EBF2)],
                ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? tierPalette.planBadgeText.withOpacity(0.45)
                : const Color(0xFFCBD9E6),
            width: selected ? 1.4 : 1.0,
          ),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x240E1E2E),
                    blurRadius: 5,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          planName,
          style: TextStyle(
            color: selected ? tierPalette.planBadgeText : MemberTheme.ink,
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Future<void> _showLiveSyncPairDialog(BuildContext context) async {
    final fleet = FleetSyncService.instance;
    final chCtrl = TextEditingController(text: fleet.channelId);
    final urlCtrl = TextEditingController(text: fleet.manualStudioUrl);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        title: const Text(
          'Live Fleet Sync & Pairing',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Status: ${fleet.lastStatus} · ${fleet.sseConnected ? "Connected" : "Polling"}',
                style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 11),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: chCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: const InputDecoration(
                  labelText: 'Fleet Channel ID',
                  labelStyle: TextStyle(color: Colors.white70, fontSize: 11),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: urlCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: const InputDecoration(
                  labelText: 'Studio LAN URL (optional, e.g. 192.168.1.5:8766)',
                  labelStyle: TextStyle(color: Colors.white70, fontSize: 11),
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () async {
              final nextCh = chCtrl.text.trim();
              if (nextCh.isNotEmpty) {
                await fleet.setChannelId(nextCh);
              }
              await fleet.setManualStudioUrl(urlCtrl.text.trim());
              await LayoutDebugController.instance.checkLiveSyncFromStudio();
              await fleet.pollNow();
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Pair & Sync Now'),
          ),
        ],
      ),
    );
    chCtrl.dispose();
    urlCtrl.dispose();
  }

  Widget _expandedWorkspace({required double railWidth}) => LayoutBuilder(
    builder: (context, contentBounds) {
      final dbg = LayoutDebugController.instance;
      final theme = dbg.effectiveDesignTheme;
      final contentHeight = contentBounds.maxHeight;
      final workspaceAccent = Color.lerp(
        Color(theme.accentPrimary),
        _workspaceAccent,
        0.25,
      )!;
      final wsRadius = (19.0 + dbg.radiusDelta).clamp(4.0, 32.0);
      final wsBorderW = (1.2 + dbg.borderWidthDelta).clamp(0.4, 5.0);
      final isFrostedGlass = theme.isGlassSurface;
      final wsAlpha = isFrostedGlass
          ? (0.18 + dbg.panelOpacity * 0.70).clamp(0.16, 0.88)
          : 0.78;
      final wsSigma = isFrostedGlass
          ? (6.0 + dbg.panelOpacity * 16.0).clamp(6.0, 22.0)
          : 8.0;
      return SizedBox(
        height: contentHeight,
        child: AnimatedContainer(
          duration: MediaQuery.of(context).disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(1.5),
          clipBehavior: Clip.none,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(theme.workspaceSurface).withValues(alpha: wsAlpha),
                Color.lerp(
                  Color(theme.workspaceSurface),
                  Color(theme.accentSecondary),
                  0.07,
                )!.withValues(alpha: (wsAlpha * 0.92).clamp(0.14, 0.86)),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(wsRadius),
            border: Border.all(
              color: Color(theme.workspaceBorder).withValues(alpha: 0.72),
              width: (wsBorderW - 0.3).clamp(0.5, 4.0),
            ),
            boxShadow: [
              BoxShadow(
                color: workspaceAccent.withValues(alpha: 0.16),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
              if (theme.useNeumorph)
                const BoxShadow(
                  color: Color(0x99FFFFFF),
                  blurRadius: 12,
                  offset: Offset(-4, -4),
                ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(
              (wsRadius - 2.0).clamp(2.0, 30.0),
            ),
            child: _WorkspaceGlassBackdrop(
              enabled: theme.surfaceStyle != StudioSurfaceStyle.skeuoMatte,
              sigma: wsSigma,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DragTarget<StudioMenuPreset>(
                    onAcceptWithDetails: (details) {
                      dbg.applyMenuPreset(details.data);
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text('Menu updated: ${details.data.name}'),
                            duration: const Duration(milliseconds: 1400),
                          ),
                        );
                    },
                    builder: (context, candidates, _) {
                      final dragHovering = candidates.isNotEmpty;
                      return SizedBox(
                        key: const ValueKey('navigation-rail'),
                        width: railWidth,
                        height: (contentHeight - 4).clamp(0.0, double.infinity),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          decoration: dragHovering
                              ? BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x8822C55E),
                                      blurRadius: 14,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                )
                              : null,
                          child: DebugBoundsTag(
                            label: 'Rail',
                            radius: 17,
                            borderWidth: 1.5,
                            color: const Color(0xFF8B5CF6),
                            child: Builder(
                              builder: (context) {
                                final railOv = dbg.overrideFor('Rail');
                                final railBaseTop = railOv.bgColorValue != null
                                    ? Color(railOv.bgColorValue!)
                                    : Color(theme.railTop);
                                final railBaseBot =
                                    railOv.bgGradientValue != null
                                    ? Color(railOv.bgGradientValue!)
                                    : railOv.bgColorValue != null
                                    ? Color.lerp(
                                        Color(railOv.bgColorValue!),
                                        Colors.black,
                                        0.20,
                                      )!
                                    : Color(theme.railBottom);
                                final customRailFrost = railOv.frostBlur > 0.1;
                                final useRailBlur =
                                    isFrostedGlass || customRailFrost;
                                final railSigma = customRailFrost
                                    ? railOv.frostBlur.clamp(2.0, 24.0)
                                    : wsSigma;
                                final railAlpha = useRailBlur
                                    ? (0.22 + dbg.panelOpacity * 0.56).clamp(
                                        0.18,
                                        0.84,
                                      )
                                    : 1.0;
                                final topClr = useRailBlur
                                    ? railBaseTop.withValues(alpha: railAlpha)
                                    : railBaseTop;
                                final botClr = useRailBlur
                                    ? railBaseBot.withValues(alpha: railAlpha)
                                    : railBaseBot;
                                final borderClr = dragHovering
                                    ? const Color(0xFF22C55E)
                                    : railOv.borderColorValue != null
                                    ? Color(railOv.borderColorValue!)
                                    : Color(
                                        theme.cardBorder,
                                      ).withValues(alpha: 0.55);
                                final railRadius = BorderRadius.circular(
                                  railOv.borderRadius ??
                                      (wsRadius - 3).clamp(8.0, 26.0),
                                );
                                final railBox = AnimatedContainer(
                                  duration:
                                      MediaQuery.of(context).disableAnimations
                                      ? Duration.zero
                                      : const Duration(milliseconds: 240),
                                  curve: Curves.easeOutCubic,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 1.5,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [topClr, botClr],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    ),
                                    borderRadius: railRadius,
                                    border: Border.all(
                                      color: borderClr,
                                      width:
                                          (dragHovering ? 2.4 : null) ??
                                          railOv.borderWidth ??
                                          (1.2 + dbg.borderWidthDelta).clamp(
                                            0.4,
                                            5.0,
                                          ),
                                    ),
                                  ),
                                  child: _navigationRail(railBgTop: topClr),
                                );
                                if (!useRailBlur) return railBox;
                                final blurredRail = BackdropFilter(
                                  filter: ui.ImageFilter.blur(
                                    sigmaX: railSigma,
                                    sigmaY: railSigma,
                                  ),
                                  child: railBox,
                                );
                                if (railOv.hasPerEdgeClip) {
                                  return ClipRect(
                                    clipper: StudioPerEdgeClipper(
                                      clipTop: railOv.effectiveEdgeClip(
                                        true,
                                        'top',
                                      ),
                                      clipRight: railOv.effectiveEdgeClip(
                                        true,
                                        'right',
                                      ),
                                      clipBottom: railOv.effectiveEdgeClip(
                                        true,
                                        'bottom',
                                      ),
                                      clipLeft: railOv.effectiveEdgeClip(
                                        true,
                                        'left',
                                      ),
                                    ),
                                    child: blurredRail,
                                  );
                                }
                                return ClipRRect(
                                  borderRadius: railRadius,
                                  clipBehavior: Clip.antiAlias,
                                  child: blurredRail,
                                );
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 3.0),
                  Expanded(
                    child: Column(
                      children: [
                        if (dbg.uiRadialCallouts && !widget.userEdition) ...[
                          RadialBenefitHaloBar(
                            accentColor: Color(theme.accentPrimary),
                            secondaryColor: Color(theme.accentSecondary),
                            compact: contentHeight < 250,
                            showArrows: !dbg.uiAuraPearlMode,
                          ),
                          const SizedBox(height: 4),
                        ],
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: MediaQuery.of(context).disableAnimations
                                ? Duration.zero
                                : const Duration(milliseconds: 220),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            child: DebugBoundsTag(
                              label: 'Workspace',
                              radius: 18,
                              color: const Color(0xFF0EA5E9),
                              child: AttendancePanel(
                                key: ValueKey(
                                  'detail-${_activeModule.name}-$_selectedSubmenu',
                                ),
                                module: _activeModule,
                                sectionIndex: _selectedSubmenu,
                                member: _member,
                                onToggleShowcase: () =>
                                    setState(() => _detailsExpanded = false),
                                onSelectSection: _selectSubmenu,
                                onViewPlan: () => _showMemberPassSheet(
                                  context,
                                  MemberPlanPalette.forPlan(_member.plan),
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
            ),
          ),
        ),
      );
    },
  );

  Color get _workspaceAccent {
    switch (_activeModule) {
      case DashboardModule.attendance:
        return const Color(0xFF0B9446);
      case DashboardModule.workout:
        return const Color(0xFF6B21D9);
      case DashboardModule.payment:
        return const Color(0xFF1976E2);
      case DashboardModule.body:
        return const Color(0xFF0E9B80);
    }
  }

  Widget _buildUnifiedFooterDock(
    LayoutDebugController dbg,
    bool compact,
    MemberPlanPalette palette,
  ) {
    final activeTheme = dbg.effectiveDesignTheme;
    final isDarkDock =
        activeTheme.styleKind == PosterStyleKind.neonLeatherRibbon ||
        activeTheme.isDarkPassCard;
    final isFrostedGlass = activeTheme.isGlassSurface;
    final dockAlpha = isFrostedGlass
        ? (0.22 + dbg.panelOpacity * 0.68).clamp(0.18, 0.90)
        : 0.90;
    final dockRadius = BorderRadius.circular(14);
    final dockContainer = Container(
      key: const ValueKey('unified-footer-dock'),
      height: compact ? 27.0 : 30.0,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDarkDock
              ? [
                  const Color(0xFF131820).withValues(alpha: dockAlpha),
                  const Color(0xFF0B0F15).withValues(alpha: dockAlpha),
                ]
              : [
                  Colors.white.withValues(alpha: dockAlpha),
                  const Color(
                    0xFFF3F4FF,
                  ).withValues(alpha: (dockAlpha * 0.94).clamp(0.16, 0.90)),
                ],
        ),
        borderRadius: dockRadius,
        border: Border.all(
          color: isDarkDock
              ? Colors.white.withValues(alpha: 0.38)
              : Colors.white.withValues(alpha: 0.95),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDarkDock
                ? const Color(0x66000000)
                : const Color(0x1E4338CA),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          if (!widget.userEdition) ...[
            Semantics(
              label: 'Theme switcher',
              button: true,
              child: InkWell(
                key: const ValueKey('quick-theme-button'),
                onTap: dbg.toggleQuickThemeTray,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  height: compact ? 20 : 22,
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: dbg.quickThemeTrayOpen
                          ? [
                              Color(dbg.effectiveDesignTheme.accentSecondary),
                              Color(dbg.effectiveDesignTheme.accentPrimary),
                            ]
                          : const [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
                    ),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x286D28D9),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.palette_rounded,
                        size: 11.5,
                        color: Colors.white,
                      ),
                      SizedBox(width: 3.5),
                      Text(
                        'Theme',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(width: 3.5),
                      Icon(Icons.tune_rounded, size: 11, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 7),
          ] else
            const SizedBox(width: 4),
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: Color(0xFF00B96B),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  flex: 3,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Container(
                      key: const ValueKey('app-edition-badge'),
                      margin: EdgeInsets.only(right: compact ? 3 : 4),
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 4 : 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: widget.userEdition
                            ? const Color(0xFF10B981)
                            : const Color(0xFF6366F1),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        widget.userEdition
                            ? 'USER • ${FleetSyncService.instance.shortDeviceId}'
                            : 'STUDIO • ${FleetSyncService.instance.shortDeviceId}',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 7.2 : 7.8,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                  ),
                ),
                Flexible(
                  flex: 2,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Container(
                      key: const ValueKey('footer-version-badge'),
                      margin: EdgeInsets.only(right: compact ? 3 : 4),
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 3.5 : 4.5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: isDarkDock
                            ? Colors.white.withValues(alpha: 0.14)
                            : const Color(0xFF0F172A).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: palette.accent.withValues(alpha: 0.45),
                          width: 0.7,
                        ),
                      ),
                      child: Text(
                        kAppVersionShortBadge,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          color: isDarkDock
                              ? Colors.white.withValues(alpha: 0.92)
                              : const Color(0xFF0F172A),
                          fontSize: compact ? 7.0 : 7.4,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: AnimatedBuilder(
                    animation: FleetSyncService.instance,
                    builder: (context, _) {
                      final fleet = FleetSyncService.instance;
                      final showLiveFleet = !FleetSyncService.isFlutterTestEnv;
                      final statusLabel = widget.userEdition
                          ? (showLiveFleet && fleet.sseConnected
                                ? 'Live Sync • #${fleet.channelId}'
                                : showLiveFleet && fleet.receiveCount > 0
                                ? 'Synced (${fleet.receiveCount}) • #${fleet.channelId}'
                                : 'Live member data • Verified pass')
                          : (showLiveFleet && fleet.sseConnected
                                ? 'Fleet Online • #${fleet.channelId}'
                                : showLiveFleet && fleet.pushCount > 0
                                ? 'Fleet Pushed (${fleet.pushCount}) • #${fleet.channelId}'
                                : 'Live member data • Live sync not connected');
                      return InkWell(
                        key: const ValueKey('footer-live-sync-status'),
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => _showLiveSyncPairDialog(context),
                        child: Text(
                          statusLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isDarkDock
                                ? Colors.white
                                : const Color(0xFF1E1B4B),
                            fontSize: compact ? 9.4 : 10.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          if (widget.userEdition) ...[
            const SizedBox(width: 4),
            Semantics(
              label: 'Open Gate Pass',
              button: true,
              child: InkWell(
                key: const ValueKey('user-gate-pass-button'),
                onTap: () => _showMemberPassSheet(context, palette),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  height: compact ? 20 : 22,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF047857), Color(0xFF065F46)],
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.qr_code_2_rounded,
                        size: 11.5,
                        color: Colors.white,
                      ),
                      SizedBox(width: 3.5),
                      Text(
                        'Pass',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ] else ...[
            const SizedBox(width: 4),
            Semantics(
              label: 'Open AI Copilot',
              button: true,
              child: InkWell(
                key: const ValueKey('quick-ai-button'),
                onTap: dbg.openAiPanel,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  height: compact ? 20 : 22,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0EA5E9), Color(0xFF1D4ED8)],
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 10,
                        color: Colors.white,
                      ),
                      SizedBox(width: 2.5),
                      Text(
                        'AI',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Semantics(
              label: 'Voice AI Command',
              button: true,
              child: InkWell(
                key: const ValueKey('quick-voice-button'),
                onTap: () {
                  dbg.openAiPanel();
                  StudioAiCopilotEngine.instance.startVoiceCommand(dbg);
                },
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  width: compact ? 20 : 22,
                  height: compact ? 20 : 22,
                  decoration: const BoxDecoration(
                    color: Color(0xFF059669),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.mic_rounded,
                    size: 11.5,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Semantics(
              label: 'Studio toggle',
              button: true,
              child: InkWell(
                key: const ValueKey('studio-toggle-button'),
                onTap: dbg.toggleEnabled,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  width: compact ? 21 : 23,
                  height: compact ? 21 : 23,
                  decoration: BoxDecoration(
                    color: isDarkDock ? const Color(0xFF1E2632) : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDarkDock
                          ? Colors.white.withValues(alpha: 0.42)
                          : const Color(0xFFE2E8F0),
                      width: 0.9,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x160F172A),
                        blurRadius: 3,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.keyboard_arrow_up_rounded,
                    size: 16,
                    color: isDarkDock ? Colors.white : const Color(0xFF1E1B4B),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
    if (!isFrostedGlass) return dockContainer;
    return ClipRRect(
      borderRadius: dockRadius,
      clipBehavior: Clip.antiAlias,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: 6.0 + dbg.panelOpacity * 14.0,
          sigmaY: 6.0 + dbg.panelOpacity * 14.0,
        ),
        child: dockContainer,
      ),
    );
  }

  Widget _navigationRail({Color? railBgTop}) {
    final items = DashboardNavigation.itemsFor(_activeModule);
    return LayoutBuilder(
      builder: (context, constraints) {
        final reduceMotion =
            MediaQuery.maybeOf(context)?.disableAnimations ?? false;
        final totalH = constraints.maxHeight;
        final innerW = (constraints.maxWidth - 6).clamp(36.0, 84.0);
        const minUnscaledH = 220.0;

        Widget buildRailColumn(double effectiveH) {
          final navH = (effectiveH - 6).clamp(110.0, 460.0);
          final itemHeight = navH / items.length;
          final tightRail = itemHeight < 30;
          final iconSize = tightRail
              ? (itemHeight * 0.40).clamp(13.0, 16.0)
              : (itemHeight * 0.42).clamp(19.0, 24.0);
          final labelSize = tightRail
              ? (itemHeight * 0.25).clamp(7.2, 8.0)
              : (itemHeight * 0.23).clamp(10.0, 11.4);

          final dbg = LayoutDebugController.instance;
          final railTheme = dbg.effectiveDesignTheme;
          final railOv = dbg.overrideFor('Rail');
          final effectiveRailTop = railBgTop ?? Color(railTheme.railTop);
          final isLightRail =
              ThemeData.estimateBrightnessForColor(effectiveRailTop) ==
              Brightness.light;
          final inactiveColor = railOv.textColorValue != null
              ? Color(railOv.textColorValue!)
              : isLightRail
              ? const Color(0xFF1E293B)
              : Color(railTheme.railText).withValues(alpha: 0.92);
          final activePillTop = dbg.menuPillTop != null
              ? Color(dbg.menuPillTop!)
              : Color(railTheme.railPillTop);
          final isLightPill =
              ThemeData.estimateBrightnessForColor(activePillTop) ==
              Brightness.light;
          final activeColor = dbg.menuActiveText != null
              ? Color(dbg.menuActiveText!)
              : isLightPill
              ? const Color(0xFF1E1B4B)
              : Colors.white;
          final indicatorStyle = dbg.menuIndicatorStyle;
          final effPillRadius = BorderRadius.circular(dbg.menuPillRadius);
          final isMasterPurpleRail =
              railTheme.styleKind == PosterStyleKind.purelyClean;
          return Column(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  // The active destination grows slightly, matching the
                  // reference rail where selected/Nutrition is emphasized.
                  flex: _selectedSubmenu == i ? 6 : 4,
                  child: Builder(
                    builder: (_) {
                      final isSelectedItem = _selectedSubmenu == i;
                      final isNutritionItem = items[i].id == 'nutrition';
                      // Section 11 Master Directive:
                      // Active Nutrition state -> Bright Lime (#B8EF32)
                      // Active Body / other states -> Royal Purple gradient (#853BEF -> #7028D9)
                      final pillTop = dbg.menuPillTop != null
                          ? Color(dbg.menuPillTop!)
                          : (isSelectedItem &&
                                isMasterPurpleRail &&
                                isNutritionItem)
                          ? const Color(0xFFB8EF32)
                          : (isSelectedItem && isMasterPurpleRail)
                          ? const Color(0xFF853BEF)
                          : activePillTop;
                      final pillBottom = dbg.menuPillBottom != null
                          ? Color(dbg.menuPillBottom!)
                          : (isSelectedItem &&
                                isMasterPurpleRail &&
                                isNutritionItem)
                          ? const Color(0xFF9BE51F)
                          : (isSelectedItem && isMasterPurpleRail)
                          ? const Color(0xFF7028D9)
                          : Color(railTheme.railPillBottom);
                      final pillFg = dbg.menuActiveText != null
                          ? Color(dbg.menuActiveText!)
                          : (isSelectedItem &&
                                isMasterPurpleRail &&
                                isNutritionItem)
                          ? const Color(0xFF26154C)
                          : (isSelectedItem && isMasterPurpleRail)
                          ? Colors.white
                          : activeColor;
                      final pillEdgeColor = dbg.menuPillBorder != null
                          ? Color(dbg.menuPillBorder!)
                          : (isMasterPurpleRail && isNutritionItem)
                          ? const Color(0xFFDDFB72)
                          : Color(
                              railTheme.accentSecondary,
                            ).withValues(alpha: 0.85);
                      return DebugBoundsTag(
                        label: 'Rail:${items[i].label}',
                        fontSize: labelSize,
                        color: const Color(0xFF7C3AED),
                        child: Semantics(
                          button: true,
                          selected: isSelectedItem,
                          label:
                              '${DashboardNavigation.moduleLabels[_activeModule]} ${items[i].label}',
                          child: InkWell(
                            key: ValueKey(
                              DashboardNavigation.keyFor(_activeModule, i),
                            ),
                            borderRadius: effPillRadius,
                            onTap: () => _selectSubmenu(i),
                            child: Transform.translate(
                              offset: Offset.zero,
                              child: Stack(
                                children: [
                                  AnimatedContainer(
                                    duration: reduceMotion
                                        ? Duration.zero
                                        : const Duration(milliseconds: 180),
                                    curve: Curves.easeOutCubic,
                                    margin: const EdgeInsets.symmetric(
                                      vertical: 1.5,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: isSelectedItem
                                          ? LinearGradient(
                                              colors: [
                                                indicatorStyle == 'glowRim'
                                                    ? pillTop.withValues(
                                                        alpha: 0.24,
                                                      )
                                                    : pillTop,
                                                indicatorStyle == 'glowRim'
                                                    ? pillBottom.withValues(
                                                        alpha: 0.16,
                                                      )
                                                    : pillBottom,
                                              ],
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                            )
                                          : null,
                                      color: isSelectedItem
                                          ? null
                                          : Colors.transparent,
                                      borderRadius: effPillRadius,
                                      border: isSelectedItem
                                          ? Border.all(
                                              color: pillEdgeColor,
                                              width: indicatorStyle == 'glowRim'
                                                  ? 1.7
                                                  : 1.2,
                                            )
                                          : null,
                                      boxShadow: isSelectedItem
                                          ? [
                                              BoxShadow(
                                                color:
                                                    (indicatorStyle == 'glowRim'
                                                            ? pillEdgeColor
                                                            : pillTop)
                                                        .withValues(
                                                          alpha:
                                                              indicatorStyle ==
                                                                  'glowRim'
                                                              ? 0.56
                                                              : 0.34,
                                                        ),
                                                blurRadius:
                                                    indicatorStyle == 'glowRim'
                                                    ? 11
                                                    : 6,
                                                offset: const Offset(0, 1.5),
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: Center(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Builder(
                                          builder: (_) {
                                            final itemId =
                                                'Rail:${items[i].label}';
                                            final ov = dbg.overrideFor(itemId);
                                            const microLabels =
                                                <String, String>{
                                                  'Overview': 'OVR',
                                                  'Insights': 'INS',
                                                  'Calendar': 'CAL',
                                                  'History': 'HIS',
                                                  'Trend': 'TRD',
                                                  'Goals': 'GOAL',
                                                  'Log': 'LOG',
                                                  'Recovery': 'RCV',
                                                  'Invoices': 'INV',
                                                  'Methods': 'MTH',
                                                  'Rewards': 'RWD',
                                                  'Body': 'BODY',
                                                  'Weight': 'WT',
                                                  'Measures': 'MEAS',
                                                  'Strength': 'STR',
                                                  'Tests': 'TEST',
                                                };
                                            final resolvedLabel = dbg
                                                .effectiveText(
                                                  itemId,
                                                  tightRail
                                                      ? (microLabels[items[i]
                                                                .label] ??
                                                            items[i].label
                                                                .substring(
                                                                  0,
                                                                  items[i]
                                                                      .label
                                                                      .length
                                                                      .clamp(
                                                                        0,
                                                                        4,
                                                                      ),
                                                                )
                                                                .toUpperCase())
                                                      : items[i].label,
                                                );
                                            final itemColor = isSelectedItem
                                                ? pillFg
                                                : inactiveColor;
                                            return Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Container(
                                                  width: iconSize + 9,
                                                  height: iconSize + 9,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: isSelectedItem
                                                        ? pillFg.withValues(
                                                            alpha: 0.16,
                                                          )
                                                        : Colors.white
                                                              .withValues(
                                                                alpha:
                                                                    isLightRail
                                                                    ? 0.45
                                                                    : 0.12,
                                                              ),
                                                  ),
                                                  child: Icon(
                                                    dbg.effectiveIcon(
                                                      itemId,
                                                      items[i].icon,
                                                    ),
                                                    color: itemColor,
                                                    size: iconSize,
                                                  ),
                                                ),
                                                const SizedBox(height: 1.5),
                                                dbg.wrapElementTextBg(
                                                  itemId,
                                                  Text(
                                                    resolvedLabel,
                                                    maxLines: 1,
                                                    style: dbg
                                                        .resolveElementTextStyle(
                                                          itemId,
                                                          TextStyle(
                                                            color: itemColor,
                                                            fontFamily:
                                                                ov.fontFamily ??
                                                                railOv
                                                                    .fontFamily,
                                                            fontSize: labelSize,
                                                            height: 1.02,
                                                            fontWeight:
                                                                isSelectedItem
                                                                ? FontWeight
                                                                      .w900
                                                                : FontWeight
                                                                      .w700,
                                                          ),
                                                        ),
                                                  ),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 3,
                                                        vertical: 1,
                                                      ),
                                                  radius: 5,
                                                ),
                                              ],
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (isSelectedItem &&
                                      indicatorStyle == 'leftBar')
                                    Positioned(
                                      left: 1,
                                      top: 6,
                                      bottom: 6,
                                      width: 3.5,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: pillEdgeColor,
                                          borderRadius: BorderRadius.circular(
                                            99,
                                          ),
                                        ),
                                      ),
                                    )
                                  else if (isSelectedItem &&
                                      indicatorStyle == 'notch')
                                    Positioned(
                                      right: 1,
                                      top: 8,
                                      bottom: 8,
                                      width: 3.5,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: pillEdgeColor,
                                          borderRadius: BorderRadius.circular(
                                            99,
                                          ),
                                        ),
                                      ),
                                    )
                                  else if (isSelectedItem &&
                                      indicatorStyle == 'floatingDot')
                                    Positioned(
                                      right: 4,
                                      top: 4,
                                      child: Container(
                                        width: 5.5,
                                        height: 5.5,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: pillEdgeColor,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          );
        }

        // Single clean Rail container paints the theme/custom gradient in
        // `_expandedWorkspace`; keep inner wrapper transparent so theme/custom
        // Rail colors & contrast always show without white/navy double borders.
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 1.5, horizontal: 0.5),
          child: Column(
            children: [
              InkWell(
                key: const ValueKey('rail-autohide-toggle'),
                borderRadius: BorderRadius.circular(8),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    if (_railCollapsed) {
                      _railCollapsed = false;
                    } else {
                      _railAutoHide = !_railAutoHide;
                      if (_railAutoHide) _railCollapsed = true;
                    }
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Icon(
                    _railCollapsed
                        ? Icons.chevron_right_rounded
                        : (_railAutoHide
                              ? Icons.push_pin_rounded
                              : Icons.compress_rounded),
                    size: 12,
                    color: Color(
                      LayoutDebugController
                          .instance
                          .effectiveDesignTheme
                          .accentPrimary,
                    ),
                  ),
                ),
              ),
              if (_railCollapsed)
                Expanded(
                  child: InkWell(
                    key: const ValueKey('rail-collapsed-expand-strip'),
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _railCollapsed = false),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              items[_selectedSubmenu.clamp(0, items.length - 1)]
                                  .icon,
                              size: 14,
                              color: Color(
                                LayoutDebugController
                                    .instance
                                    .effectiveDesignTheme
                                    .accentPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              items[_selectedSubmenu.clamp(0, items.length - 1)]
                                  .label
                                  .substring(
                                    0,
                                    items[_selectedSubmenu.clamp(
                                          0,
                                          items.length - 1,
                                        )]
                                        .label
                                        .length
                                        .clamp(0, 3),
                                  )
                                  .toUpperCase(),
                              style: TextStyle(
                                fontSize: 6.5,
                                fontWeight: FontWeight.w900,
                                color: Color(
                                  LayoutDebugController
                                      .instance
                                      .effectiveDesignTheme
                                      .railText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else
                Expanded(
                  child: totalH < minUnscaledH
                      ? FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topCenter,
                          child: SizedBox(
                            width: innerW,
                            height: minUnscaledH - 22,
                            child: buildRailColumn(minUnscaledH - 22),
                          ),
                        )
                      : buildRailColumn(totalH - 22),
                ),
            ],
          ),
        );
      },
    );
  }

  void _showNotificationsSheet(
    BuildContext context,
    MemberPlanPalette palette,
  ) {
    HapticFeedback.selectionClick();
    final alertService = AiAlertService.instance;
    unawaited(alertService.dismissActive());
    unawaited(alertService.refresh());

    String formatAlertAge(int tsMs) {
      if (tsMs <= 0) return 'now';
      final diff = DateTime.now().difference(
        DateTime.fromMillisecondsSinceEpoch(tsMs),
      );
      if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return '${diff.inDays}d ago';
    }

    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => AnimatedBuilder(
        animation: alertService,
        builder: (ctx, _) {
          final st = alertService.settings;
          final aiList = alertService.alerts;
          final totalUpdates = _member.updatesCount + alertService.unreadCount;
          final ringerLabel = st.isSilentOrVibrate
              ? (st.ringerMode == 'silent'
                    ? 'Silent -> Vibrate'
                    : 'Vibrate Mode')
              : 'Normal -> Ring';
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.82,
            ),
            child: Container(
              key: const ValueKey('notifications-preview-sheet'),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFFFFF), Color(0xFFF3F8F4)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(26),
                ),
                border: Border.all(color: MemberTheme.glassEdge, width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x28000000),
                    blurRadius: 16,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: palette.accentSoft,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          Icons.notifications_active_rounded,
                          color: palette.accent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          '${_member.updatesLabel} ($totalUpdates)',
                          style: const TextStyle(
                            color: MemberTheme.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: st.isSilentOrVibrate
                              ? const Color(0xFFEDE9FE)
                              : const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          ringerLabel,
                          style: TextStyle(
                            color: st.isSilentOrVibrate
                                ? const Color(0xFF5B21B6)
                                : const Color(0xFF166534),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            key: const ValueKey('ai-alerts-panel'),
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(
                                  0xFF38BDF8,
                                ).withValues(alpha: 0.45),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.smart_toy_rounded,
                                      color: Color(0xFF4ADE80),
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                    const Expanded(
                                      child: Text(
                                        'AI Task & Question Alerts',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    Switch(
                                      key: const ValueKey(
                                        'ai-alerts-enabled-switch',
                                      ),
                                      value: st.alertsEnabled,
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      onChanged: (val) => alertService
                                          .updateSettings(alertsEnabled: val),
                                    ),
                                  ],
                                ),
                                const Text(
                                  'Silent -> अलग Vibrate | Sound -> अलग Ring | Question पर तुरंत अलग अलर्ट',
                                  style: TextStyle(
                                    color: Color(0xFFCBD5E1),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final m in const [
                                      ('smart', 'Smart 60s'),
                                      ('single', 'Single'),
                                      ('ongoing', 'Ongoing'),
                                    ])
                                      ChoiceChip(
                                        key: ValueKey('ai-mode-${m.$1}'),
                                        label: Text(
                                          m.$2,
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                          ),
                                        ),
                                        selected: st.repeatMode == m.$1,
                                        visualDensity: VisualDensity.compact,
                                        onSelected: (_) => alertService
                                            .updateSettings(repeatMode: m.$1),
                                      ),
                                    FilterChip(
                                      key: const ValueKey(
                                        'ai-alerts-dnd-switch',
                                      ),
                                      label: const Text(
                                        'Alarm Override',
                                        style: TextStyle(fontSize: 10.5),
                                      ),
                                      selected: st.overrideDndAlarm,
                                      visualDensity: VisualDensity.compact,
                                      onSelected: (v) => alertService
                                          .updateSettings(overrideDndAlarm: v),
                                    ),
                                  ],
                                ),
                                if (!st.notificationPermission) ...[
                                  const SizedBox(height: 6),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      onPressed: () =>
                                          alertService.requestPermission(),
                                      icon: const Icon(
                                        Icons.notifications_on_rounded,
                                        size: 16,
                                      ),
                                      label: const Text(
                                        'Allow Android Notifications',
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    ActionChip(
                                      key: const ValueKey('ai-test-apk-btn'),
                                      backgroundColor: const Color(0xFF14532D),
                                      label: const Text(
                                        'Test APK Ring',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      onPressed: () => alertService.triggerAlert(
                                        type: 'apk_ready',
                                        title: 'APK Build Ready (Test)',
                                        body:
                                            'नया BAD GYM APK डाउनलोड व इंस्टॉल के लिए तैयार है।',
                                      ),
                                    ),
                                    ActionChip(
                                      key: const ValueKey(
                                        'ai-test-question-btn',
                                      ),
                                      backgroundColor: const Color(0xFF78350F),
                                      label: const Text(
                                        'Test Question',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      onPressed: () => alertService.triggerAlert(
                                        type: 'question',
                                        title: 'AI Question Waiting (Test)',
                                        body:
                                            'AI आपसे सवाल पूछकर रुका है — कृपया जवाब दें।',
                                      ),
                                    ),
                                    ActionChip(
                                      key: const ValueKey('ai-dismiss-btn'),
                                      backgroundColor: const Color(0xFF7F1D1D),
                                      label: const Text(
                                        'Stop Ring',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      onPressed: () =>
                                          alertService.dismissActive(),
                                    ),
                                    if (aiList.isNotEmpty)
                                      ActionChip(
                                        key: const ValueKey('ai-mark-read-btn'),
                                        backgroundColor: const Color(
                                          0xFF1E293B,
                                        ),
                                        label: const Text(
                                          'Mark Read',
                                          style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 10.5,
                                          ),
                                        ),
                                        onPressed: () =>
                                            alertService.markAllRead(),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (aiList.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Recent AI Alerts',
                                    style: TextStyle(
                                      color: MemberTheme.ink,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  key: const ValueKey('ai-clear-history-btn'),
                                  onPressed: () => alertService.clearAlerts(),
                                  child: const Text(
                                    'Clear',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                ),
                              ],
                            ),
                            for (final item in aiList.take(8))
                              Container(
                                margin: const EdgeInsets.only(bottom: 7),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: item.isQuestion
                                      ? const Color(0xFFFFFBEB)
                                      : const Color(0xFFF0FDF4),
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                    color: item.isQuestion
                                        ? const Color(0xFFF59E0B)
                                        : const Color(0xFF4ADE80),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      item.isQuestion
                                          ? Icons.help_center_rounded
                                          : Icons.install_mobile_rounded,
                                      color: item.isQuestion
                                          ? const Color(0xFFD97706)
                                          : const Color(0xFF16A34A),
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  item.title,
                                                  style: TextStyle(
                                                    color: MemberTheme.ink,
                                                    fontSize: 12,
                                                    fontWeight: item.read
                                                        ? FontWeight.w700
                                                        : FontWeight.w900,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                formatAlertAge(
                                                  item.timestampMs,
                                                ),
                                                style: const TextStyle(
                                                  color: MemberTheme.muted,
                                                  fontSize: 10,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            item.body,
                                            style: const TextStyle(
                                              color: MemberTheme.muted,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          if (item.isQuestion) ...[
                                            const SizedBox(height: 6),
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              children: [
                                                InkWell(
                                                  key: ValueKey(
                                                    'ai-alert-approve-${item.id}',
                                                  ),
                                                  onTap: () {
                                                    alertService
                                                        .dismissActive();
                                                    alertService.markAllRead();
                                                    Navigator.of(
                                                      sheetContext,
                                                    ).pop();
                                                  },
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 10,
                                                          vertical: 5,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                        0xFF16A34A,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            8,
                                                          ),
                                                    ),
                                                    child: const Text(
                                                      'Approve / OK ✓',
                                                      style: TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 10.5,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                InkWell(
                                                  key: ValueKey(
                                                    'ai-alert-dismiss-${item.id}',
                                                  ),
                                                  onTap: () {
                                                    alertService
                                                        .dismissActive();
                                                    alertService.markAllRead();
                                                  },
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 10,
                                                          vertical: 5,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                        0xFFE2E8F0,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            8,
                                                          ),
                                                    ),
                                                    child: const Text(
                                                      'Stop Ring',
                                                      style: TextStyle(
                                                        color: MemberTheme.ink,
                                                        fontSize: 10.5,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                          const SizedBox(height: 10),
                          InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              _selectModule(DashboardModule.payment);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF5F5),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFFCA5A5),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.warning_amber_rounded,
                                    color: Color(0xFFFF6B6B),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      'Payment reminder: ${_member.paymentDue} due in ${_member.daysRemaining} days.',
                                      style: const TextStyle(
                                        color: MemberTheme.ink,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: MemberTheme.muted,
                                    size: 18,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              _showFreezeDetails(context);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFFFF),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFD7E1EC),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.ac_unit_rounded,
                                    color: Color(0xFF7CC8FF),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      '${_member.freezeTitle}: ${_member.freezeDateRange} (${_member.freezeDaysLeft}).',
                                      style: const TextStyle(
                                        color: MemberTheme.muted,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: MemberTheme.muted,
                                    size: 18,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.accent,
                        foregroundColor: const Color(0xFF16233A),
                        minimumSize: const Size.fromHeight(42),
                      ),
                      onPressed: () {
                        unawaited(alertService.dismissActive());
                        Navigator.of(sheetContext).pop();
                      },
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showFreezeDetails(BuildContext context) {
    HapticFeedback.selectionClick();
    final palette = MemberPlanPalette.forPlan(_member.plan);
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFFFFF), Color(0xFFF1F8F4)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            border: Border.all(color: const Color(0xFFD7E1EC), width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0x2E16233A),
                blurRadius: 16,
                offset: Offset(0, -4),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Image.asset(
                      key: const ValueKey('freeze-snowflake-artwork'),
                      'assets/material_pack/inbox/PulseVault/23_freeze_snowflake_graphic.webp',
                      width: 32,
                      height: 32,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        _member.freezeTitle,
                        style: TextStyle(
                          color: palette.accent,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF7B2AD6), Color(0xFF560AC4)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        _member.freezeDaysLeft,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 3.05,
                    child: Image.asset(
                      'assets/material_pack/inbox/PulseVault/freeze_ice_mountain_shell_alt.jpg',
                      key: const ValueKey('freeze-preview-artwork'),
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Freeze request preview',
                  style: TextStyle(
                    color: MemberTheme.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_member.freezeSubtitle} · ${_member.freezeDateRange}',
                  style: const TextStyle(
                    color: Color(0xFF1E3A5F),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Demo preview only. No freeze request has been submitted and no membership dates have changed.',
                  style: TextStyle(
                    color: MemberTheme.muted,
                    fontSize: 12.5,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.accent,
                      foregroundColor: const Color(0xFF16233A),
                      minimumSize: const Size.fromHeight(42),
                    ),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('Close preview'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showMemberProfile(BuildContext context) {
    HapticFeedback.selectionClick();
    const plans = ['Spark Plan', 'Silver Plan', 'Gold Plan', 'Diamond Plan'];
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final palette = MemberPlanPalette.forPlan(_member.plan);
          return Container(
            key: const ValueKey('member-profile-preview'),
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFFFFF), Color(0xFFF3F8F4)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(26),
              ),
              border: Border.all(color: MemberTheme.glassEdge, width: 1.5),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFF4AE), Color(0xFFD5920A)],
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                'assets/material_pack/inbox/PulseVault/portrait_gold_plate_v2.png',
                                fit: BoxFit.cover,
                              ),
                              Image.asset(
                                'assets/material_pack/inbox/PulseVault/ashwani_hero_cutout.png',
                                fit: BoxFit.contain,
                                alignment: Alignment.bottomCenter,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _member.name,
                              style: const TextStyle(
                                color: MemberTheme.ink,
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              '${_member.memberId} · ${_member.age} · ${_member.gender}',
                              style: const TextStyle(
                                color: MemberTheme.muted,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Switch Plan Tier',
                    style: TextStyle(
                      color: MemberTheme.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final planName in plans)
                        _buildPlanTierPill(
                          planName,
                          onAfterSelect: () => setSheetState(() {}),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Material(
                    color: MemberTheme.glass,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: MemberTheme.glassEdge),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 2,
                      ),
                      child: Column(
                        children: [
                          SwitchListTile(
                            key: const ValueKey('profile-active-switch'),
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: Text(
                              'Status: ${_member.status}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            value: _member.isActive,
                            onChanged: (val) {
                              HapticFeedback.selectionClick();
                              _updateMember(
                                _member.copyWith(
                                  status: val ? 'Active' : 'Inactive',
                                ),
                              );
                              setSheetState(() {});
                            },
                          ),
                          const Divider(height: 1, color: Color(0xFFE6F3EC)),
                          SwitchListTile(
                            key: const ValueKey('profile-checkin-switch'),
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: Text(
                              'Activity: ${_member.activityLabel}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            value: _member.activityLabel.toLowerCase().contains(
                              'in',
                            ),
                            onChanged: (isIn) {
                              HapticFeedback.selectionClick();
                              _updateMember(
                                _member.copyWith(
                                  activityLabel: isIn
                                      ? 'Check-in'
                                      : 'Check-out',
                                  activityTime: isIn
                                      ? 'Today, 6:50 AM'
                                      : 'Today, 7:45 PM',
                                ),
                              );
                              setSheetState(() {});
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Membership Days: ${_member.membershipDays} / ${_member.membershipTotalDays} (${(_member.membershipProgress * 100).round()}%)',
                    style: const TextStyle(
                      color: MemberTheme.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Slider(
                    key: const ValueKey('profile-days-slider'),
                    value: _member.membershipDays.toDouble(),
                    min: 0,
                    max: _member.membershipTotalDays.toDouble(),
                    divisions: _member.membershipTotalDays,
                    onChanged: (v) {
                      final days = v.round();
                      _updateMember(
                        _member.copyWith(
                          membershipDays: days,
                          daysRemaining: (_member.membershipTotalDays - days)
                              .clamp(0, 365),
                        ),
                      );
                      setSheetState(() {});
                    },
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const ValueKey('member-freeze-preview'),
                          onPressed: () => _showFreezeDetails(sheetContext),
                          icon: const Icon(Icons.ac_unit_rounded, size: 16),
                          label: const Text('Freeze preview'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: MemberTheme.iceInk,
                            side: const BorderSide(
                              color: MemberTheme.glassEdge,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: palette.accent,
                            foregroundColor: const Color(0xFF16233A),
                            minimumSize: const Size.fromHeight(42),
                          ),
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: const Text('Close profile'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showMemberPassSheet(BuildContext context, MemberPlanPalette palette) {
    HapticFeedback.selectionClick();
    final store = GymActivityStore.instance;
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => AnimatedBuilder(
        animation: store,
        builder: (sheetContext, _) {
          final activeVisit = store.currentVisitFor(_member.memberId);
          final isInGym = activeVisit != null;
          return Container(
            key: const ValueKey('member-pass-sheet'),
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFFFFF), Color(0xFFF3F8F4)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(26),
              ),
              border: Border.all(color: MemberTheme.glassEdge, width: 1.5),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    key: const ValueKey('member-pass-art-hero'),
                    height: 92,
                    padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                    // Owner b155: dark green hero -> light mint glass.
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFFFFF), Color(0xFFEAF7F0)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFFD9C46A),
                        width: 1.1,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x2616233A),
                          blurRadius: 10,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'MEMBER PASS',
                                maxLines: 1,
                                style: TextStyle(
                                  color: Color(0xFF8A6A12),
                                  fontSize: 9.5,
                                  height: 1,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.9,
                                ),
                              ),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  _member.name,
                                  maxLines: 1,
                                  style: const TextStyle(
                                    color: MemberTheme.ink,
                                    fontSize: 16,
                                    height: 1.05,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_member.plan} · ${_member.memberId}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: MemberTheme.muted,
                                  fontSize: 9.2,
                                  height: 1,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Semantics(
                          image: true,
                          label: 'Member pass artwork',
                          child: SizedBox(
                            width: 92,
                            height: 92,
                            // The owner master is a black-background render. The
                            // emerald-plate derivative is pre-composited instead
                            // of blended at runtime: a ColorFiltered
                            // BlendMode.lighten layer flooded the whole sheet
                            // surface with the plate colour on the Mali/Impeller
                            // release build.
                            child: Image.asset(
                              'assets/material_pack/inbox/PulseVault/spark_pass_tag_emerald_plate.png',
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: palette.planBadgeGradient,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white),
                        ),
                        child: Text(
                          _member.passTagTitle.replaceAll('\n', ' '),
                          style: TextStyle(
                            color: palette.planBadgeText,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isInGym
                              ? const Color(0xFFE3F8EA)
                              : const Color(0xFFEEF2F7),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isInGym
                                ? const Color(0xFF7BD89E)
                                : const Color(0xFFC5D2E0),
                          ),
                        ),
                        child: Text(
                          isInGym ? 'IN GYM' : 'READY',
                          style: TextStyle(
                            color: isInGym
                                ? const Color(0xFF0A7A38)
                                : const Color(0xFF5E7186),
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_member.name} · ${_member.memberId}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: MemberTheme.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFF86EFAC)),
                    ),
                    child: CustomPaint(
                      painter: _ScannerReticlePainter(color: palette.accent),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: SizedBox(
                          width: 118,
                          height: 118,
                          child: CustomPaint(
                            painter: _MemberQrPainter(
                              seed: _member.memberId,
                              foreground: MemberTheme.ink,
                              accent: palette.accent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: 200,
                    height: 28,
                    child: CustomPaint(
                      painter: _ScanBarcodePainter(color: MemberTheme.ink),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const ValueKey('scan-toggle-visit-btn'),
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            if (!isInGym) {
                              store.startVisit(
                                memberId: _member.memberId,
                                memberName: _member.name,
                                source: 'QR Gate Scan Demo',
                              );
                              _updateMember(
                                _member.copyWith(
                                  activityLabel: 'Check-in',
                                  activityTime: 'Just now',
                                  status: 'Active',
                                ),
                              );
                            } else {
                              store.checkOutMember(
                                memberId: _member.memberId,
                                memberName: _member.name,
                                source: 'QR Gate Scan Demo',
                              );
                              _updateMember(
                                _member.copyWith(
                                  activityLabel: 'Check-out',
                                  activityTime: 'Just now',
                                ),
                              );
                            }
                          },
                          icon: Icon(
                            isInGym
                                ? Icons.logout_rounded
                                : Icons.login_rounded,
                            size: 16,
                          ),
                          label: Text(
                            isInGym ? 'Check-out' : 'Check-in',
                            maxLines: 1,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: palette.accent,
                            foregroundColor: const Color(0xFF16233A),
                            minimumSize: const Size.fromHeight(42),
                          ),
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: const Text('Done'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Deterministic crisp 21x21 gate-pass QR matrix seeded by member ID.
class _MemberQrPainter extends CustomPainter {
  const _MemberQrPainter({
    required this.seed,
    required this.foreground,
    required this.accent,
  });

  final String seed;
  final Color foreground;
  final Color accent;

  bool _inFinder(int r, int c) {
    final topLeft = r < 7 && c < 7;
    final topRight = r < 7 && c >= 14;
    final bottomLeft = r >= 14 && c < 7;
    return topLeft || topRight || bottomLeft;
  }

  void _drawFinder(Canvas canvas, double cell, int originR, int originC) {
    final x = originC * cell;
    final y = originR * cell;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, cell * 7, cell * 7),
        Radius.circular(cell * 1.1),
      ),
      Paint()..color = foreground,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + cell, y + cell, cell * 5, cell * 5),
        Radius.circular(cell * 0.6),
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + cell * 2, y + cell * 2, cell * 3, cell * 3),
        Radius.circular(cell * 0.5),
      ),
      Paint()..color = accent,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    const n = 21;
    final cell = size.shortestSide / n;
    final darkPaint = Paint()..color = foreground;
    var hash = 2166136261;
    for (final code in seed.codeUnits) {
      hash ^= code;
      hash = (hash * 16777619) & 0x7fffffff;
    }

    _drawFinder(canvas, cell, 0, 0);
    _drawFinder(canvas, cell, 0, 14);
    _drawFinder(canvas, cell, 14, 0);

    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        if (_inFinder(r, c)) continue;
        // Clear center emblem zone
        if (r >= 9 && r <= 11 && c >= 9 && c <= 11) continue;
        final bitSeed = (hash ^ ((r * 31 + c * 17) * 2654435761)) & 0xFF;
        if ((bitSeed % 11) < 5 ||
            (r == 6 && c % 2 == 0) ||
            (c == 6 && r % 2 == 0)) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                c * cell + cell * 0.08,
                r * cell + cell * 0.08,
                cell * 0.84,
                cell * 0.84,
              ),
              Radius.circular(cell * 0.22),
            ),
            darkPaint,
          );
        }
      }
    }

    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      cell * 1.15,
      Paint()..color = accent,
    );
  }

  @override
  bool shouldRepaint(covariant _MemberQrPainter old) =>
      old.seed != seed || old.foreground != foreground || old.accent != accent;
}

class _ScannerReticlePainter extends CustomPainter {
  const _ScannerReticlePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    const arm = 18.0;
    const r = 10.0;
    final w = size.width;
    final h = size.height;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(0, arm)
        ..lineTo(0, r)
        ..quadraticBezierTo(0, 0, r, 0)
        ..lineTo(arm, 0),
      p,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(w - arm, 0)
        ..lineTo(w - r, 0)
        ..quadraticBezierTo(w, 0, w, r)
        ..lineTo(w, arm),
      p,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(0, h - arm)
        ..lineTo(0, h - r)
        ..quadraticBezierTo(0, h, r, h)
        ..lineTo(arm, h),
      p,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(w - arm, h)
        ..lineTo(w - r, h)
        ..quadraticBezierTo(w, h, w, h - r)
        ..lineTo(w, h - arm),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant _ScannerReticlePainter old) =>
      old.color != color;
}

class _ScanBarcodePainter extends CustomPainter {
  const _ScanBarcodePainter({required this.color});
  final Color color;

  static const _bars = [
    2.0,
    1.0,
    3.0,
    1.0,
    1.5,
    2.5,
    1.0,
    2.0,
    1.0,
    3.0,
    1.2,
    2.0,
    1.0,
    2.5,
    1.5,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    final total = _bars.fold<double>(0, (a, b) => a + b) + (_bars.length - 1);
    final u = size.width / total;
    var x = 0.0;
    for (final b in _bars) {
      final w = b * u;
      canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), p);
      x += w + u;
    }
  }

  @override
  bool shouldRepaint(covariant _ScanBarcodePainter old) => old.color != color;
}

/// Full-bleed owner-selected background image for the dashboard canvas
/// (Global → Set BG Img). Falls back to nothing when the file is gone.
class _WorkspaceGlassBackdrop extends StatelessWidget {
  const _WorkspaceGlassBackdrop({
    required this.enabled,
    this.sigma = 8.0,
    required this.child,
  });

  final bool enabled;
  final double sigma;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return BackdropFilter(
      key: const ValueKey('workspace-glass-backdrop'),
      filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
      child: child,
    );
  }
}

class _DashboardBgImage extends StatelessWidget {
  const _DashboardBgImage({required this.src, this.fit = BoxFit.cover});

  final String src;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final path = src.replaceFirst('file://', '');
    if (path.startsWith('/')) {
      return Image.file(
        File(path),
        fit: fit,
        filterQuality: FilterQuality.high,
        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
      );
    }
    return Image.asset(
      src,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
    );
  }
}
