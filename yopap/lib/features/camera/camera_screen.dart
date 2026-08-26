import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import '../../core/ai/frame_analyzer.dart';
import '../../core/ai/pose_detector.dart';
import '../../core/guidance/photography_guidance.dart';
import '../../core/services/voice_guidance.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/yopap_widgets.dart';
import '../../app.dart';

/// Screen 5 — Camera / AI Guidance Screen.
///
/// Displays an undistorted full-screen camera preview, real-time human pose understanding,
/// high-confidence person detection, auto capture countdown, voice guidance TTS, and camera controls.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnim;

  // Camera session state
  List<CameraDescription> _availableCameras = [];
  int _selectedCameraIndex = 0;
  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  bool _isCapturing = false;
  FlashMode _flashMode = FlashMode.off;
  String? _cameraError;

  // Frame Analysis & Pose Guidance state
  final OnDeviceFrameAnalyzer _frameAnalyzer =
      OnDeviceFrameAnalyzer(throttleMs: 350);
  FrameAnalysisResult? _currentAnalysis;
  String _selectedStyle = 'Natural';
  bool _voiceEnabled = true;
  int _guidanceStep = 0;
  Timer? _guidanceTimer;

  // Auto Capture & Voice Guidance State
  bool _autoCaptureEnabled = true;
  bool _hasAutoCaptured = false;
  int _autoCaptureSecondsRemaining = 0;
  Timer? _autoCaptureCountdownTimer;
  int _readyFrameCount = 0;
  int _unreadyFrameCount = 0;

  final List<String> _styles = [
    'Natural',
    'Cinematic',
    'Portrait',
    'Landscape',
    'Travel',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _initCamera();

    // Guidance fallback timer
    _guidanceTimer = Timer.periodic(const Duration(milliseconds: 3500), (_) {
      if (mounted && _currentAnalysis == null) {
        setState(() {
          _guidanceStep++;
        });
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _cancelAutoCapture();
      if (mounted) {
        setState(() {
          _isCameraInitialized = false;
        });
      }
      if (controller.value.isStreamingImages) {
        controller.stopImageStream();
      }
      controller.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera(_selectedCameraIndex);
    }
  }

  Future<void> _initCamera([int cameraIndex = 0]) async {
    try {
      if (_availableCameras.isEmpty) {
        _availableCameras = await availableCameras();
      }

      if (_availableCameras.isEmpty) {
        if (mounted) {
          setState(() {
            _cameraError = 'No camera device available';
          });
        }
        return;
      }

      _selectedCameraIndex = cameraIndex % _availableCameras.length;
      final camera = _availableCameras[_selectedCameraIndex];

      final oldController = _cameraController;
      if (oldController != null) {
        _isCameraInitialized = false;
        if (oldController.value.isStreamingImages) {
          await oldController.stopImageStream();
        }
        await oldController.dispose();
      }

      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      _cameraController = controller;
      await controller.initialize();
      await controller.setFlashMode(_flashMode);

      // Reset auto capture state for new camera session
      _hasAutoCaptured = false;

      // Start live frame analysis stream
      try {
        await controller.startImageStream((image) async {
          if (!mounted || _isCapturing) return;
          final result = await _frameAnalyzer.processFrame(image);
          if (result != null && mounted) {
            setState(() {
              _currentAnalysis = result;
            });
            _evaluateAutoCaptureAndVoice();
          }
        });
      } catch (_) {
        // Fallback gracefully if image stream unsupported
      }

      if (!mounted) return;
      setState(() {
        _isCameraInitialized = true;
        _cameraError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cameraError = 'Failed to initialize camera: $e';
      });
    }
  }

  void _evaluateAutoCaptureAndVoice() {
    if (!mounted || _isCapturing) return;

    final GuidanceState guidance = _currentAnalysis != null
        ? PhotographyGuidanceEngine.evaluateFrame(
            frame: _currentAnalysis!,
            style: _selectedStyle,
          )
        : PhotographyGuidanceEngine.getFallbackGuidance(
            style: _selectedStyle,
            stepIndex: _guidanceStep,
          );

    // Speak voice guidance prompt via VoiceGuidanceService
    if (_voiceEnabled) {
      VoiceGuidanceService().speak(guidance.voiceInstruction);
    }

    // Auto Capture logic with readiness stability buffer
    if (_autoCaptureEnabled &&
        !_hasAutoCaptured &&
        guidance.readiness == ReadinessState.ready) {
      _readyFrameCount++;
      _unreadyFrameCount = 0;

      if (_readyFrameCount >= 2) {
        if (_autoCaptureCountdownTimer == null ||
            !_autoCaptureCountdownTimer!.isActive) {
          setState(() {
            _autoCaptureSecondsRemaining = 2;
          });
          if (_voiceEnabled) {
            VoiceGuidanceService().speak('Hold still. Perfect.', force: true);
          }

          _autoCaptureCountdownTimer =
              Timer.periodic(const Duration(seconds: 1), (timer) {
            if (!mounted) {
              timer.cancel();
              return;
            }
            if (_autoCaptureSecondsRemaining > 1) {
              setState(() {
                _autoCaptureSecondsRemaining--;
              });
            } else {
              timer.cancel();
              _autoCaptureSecondsRemaining = 0;
              _hasAutoCaptured = true;
              _onShutter();
            }
          });
        }
      }
    } else {
      if (guidance.readiness != ReadinessState.ready) {
        _readyFrameCount = 0;
        _unreadyFrameCount++;
        if (_unreadyFrameCount >= 3) {
          _cancelAutoCapture();
        }
      }
    }
  }

  void _cancelAutoCapture() {
    _readyFrameCount = 0;
    _unreadyFrameCount = 0;
    _autoCaptureCountdownTimer?.cancel();
    _autoCaptureCountdownTimer = null;
    if (_autoCaptureSecondsRemaining != 0 && mounted) {
      setState(() {
        _autoCaptureSecondsRemaining = 0;
      });
    }
  }

  Future<void> _switchCamera() async {
    if (_availableCameras.length < 2 || _isCapturing) return;
    _cancelAutoCapture();
    final nextIndex = (_selectedCameraIndex + 1) % _availableCameras.length;
    await _initCamera(nextIndex);
  }

  Future<void> _toggleFlashMode() async {
    if (_cameraController == null || !_isCameraInitialized || _isCapturing) {
      return;
    }

    final nextMode = switch (_flashMode) {
      FlashMode.off => FlashMode.auto,
      FlashMode.auto => FlashMode.always,
      FlashMode.always => FlashMode.off,
      _ => FlashMode.off,
    };

    try {
      await _cameraController!.setFlashMode(nextMode);
      if (mounted) {
        setState(() {
          _flashMode = nextMode;
        });
      }
    } catch (_) {}
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is String) {
      _selectedStyle = _styles.firstWhere(
        (s) => s.toLowerCase() == arg.toLowerCase(),
        orElse: () => 'Natural',
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelAutoCapture();
    _guidanceTimer?.cancel();
    _pulseController.dispose();
    VoiceGuidanceService().stop();
    if (_cameraController?.value.isStreamingImages == true) {
      _cameraController?.stopImageStream();
    }
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _onShutter() async {
    if (_isCapturing) return;
    _cancelAutoCapture();

    if (_voiceEnabled) {
      VoiceGuidanceService().speak('Photo captured', force: true);
    }

    if (_cameraController != null &&
        _isCameraInitialized &&
        _cameraController!.value.isInitialized) {
      setState(() {
        _isCapturing = true;
      });

      try {
        if (_cameraController!.value.isStreamingImages) {
          await _cameraController!.stopImageStream();
        }
        final XFile photo = await _cameraController!.takePicture();
        if (!mounted) return;
        Navigator.of(context).pushNamed(
          AppRoutes.photoReview,
          arguments: photo.path,
        );
      } catch (e) {
        if (!mounted) return;
        Navigator.of(context).pushNamed(AppRoutes.photoReview);
      } finally {
        if (mounted) {
          setState(() {
            _isCapturing = false;
          });
        }
      }
    } else {
      Navigator.of(context).pushNamed(AppRoutes.photoReview);
    }
  }

  @override
  Widget build(BuildContext context) {
    final GuidanceState guidance = _currentAnalysis != null
        ? PhotographyGuidanceEngine.evaluateFrame(
            frame: _currentAnalysis!,
            style: _selectedStyle,
          )
        : PhotographyGuidanceEngine.getFallbackGuidance(
            style: _selectedStyle,
            stepIndex: _guidanceStep,
          );

    final HumanSubject person = guidance.personSubject;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Undistorted live camera viewfinder ───────────────────────
          _CameraViewfinder(
            controller: _cameraController,
            isInitialized: _isCameraInitialized,
            error: _cameraError,
            pulseAnim: _pulseAnim,
          ),

          // ── Top overlay bar ───────────────────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _TopBar(
              selectedStyle: _selectedStyle,
              styles: _styles,
              voiceEnabled: _voiceEnabled,
              autoCaptureEnabled: _autoCaptureEnabled,
              flashMode: _flashMode,
              hasMultipleCameras: _availableCameras.length > 1,
              onStyleChanged: (s) => setState(() => _selectedStyle = s),
              onVoiceToggle: () =>
                  setState(() => _voiceEnabled = !_voiceEnabled),
              onAutoCaptureToggle: () {
                setState(() {
                  _autoCaptureEnabled = !_autoCaptureEnabled;
                  _hasAutoCaptured = false;
                });
                if (!_autoCaptureEnabled) _cancelAutoCapture();
              },
              onFlashToggle: _toggleFlashMode,
              onSwitchCamera: _switchCamera,
              onSettings: () =>
                  Navigator.of(context).pushNamed(AppRoutes.settings),
              onBack: () => Navigator.of(context).pop(),
            ),
          ),

          // ── AI guidance status badges ─────────────────────────────────
          Positioned(
            top: 110,
            left: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SubjectDetectedBadge(person: person, style: _selectedStyle),
                const SizedBox(height: 8),
                AIStatusBadge(
                  label: guidance.lightingStatus,
                  status: guidance.lightingLevel,
                ),
                const SizedBox(height: 8),
                AIStatusBadge(
                  label: guidance.compositionStatus,
                  status: guidance.compositionLevel,
                ),
              ],
            ),
          ),

          // ── Capture Readiness / Auto Capture Countdown Badge ──────────
          Positioned(
            top: 110,
            right: 16,
            child: _CaptureReadinessBadge(
              readiness: guidance.readiness,
              autoCaptureSeconds: _autoCaptureSecondsRemaining,
            ),
          ),

          // ── Subject positioning arrows ────────────────────────────────
          if (guidance.suggestedDirection != null)
            Positioned(
              top: 0,
              bottom: 0,
              right: 20,
              child: _DirectionArrows(
                  direction: guidance.suggestedDirection!),
            ),

          // ── Voice guidance area ───────────────────────────────────────
          Positioned(
            bottom: 140,
            left: 24,
            right: 24,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: guidance.readiness == ReadinessState.ready
                        ? YoPAPColors.gold
                        : YoPAPColors.gold.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _voiceEnabled ? Icons.mic : Icons.mic_off,
                      color: _voiceEnabled
                          ? YoPAPColors.gold
                          : YoPAPColors.textMuted,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        _voiceEnabled
                            ? guidance.voiceInstruction
                            : 'Voice guidance off',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontStyle: FontStyle.italic,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Bottom shutter area ───────────────────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _BottomShutterBar(
              onShutter: _onShutter,
              selectedStyle: _selectedStyle,
              isCapturing: _isCapturing,
              isRealAnalysis: guidance.isRealAnalysis,
              autoCaptureEnabled: _autoCaptureEnabled,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Camera sub-widgets
// ---------------------------------------------------------------------------

class _SubjectDetectedBadge extends StatelessWidget {
  const _SubjectDetectedBadge({
    required this.person,
    required this.style,
  });

  final HumanSubject person;
  final String style;

  @override
  Widget build(BuildContext context) {
    final bool isLandscape = style.toLowerCase() == 'landscape';
    final bool isDetected = person.isPersonDetected;

    final color = isDetected
        ? YoPAPColors.success
        : (isLandscape ? YoPAPColors.gold : YoPAPColors.warning);

    final text = isDetected
        ? 'Person Detected'
        : (isLandscape ? 'Landscape Scene' : 'No Person');

    final icon = isDetected
        ? Icons.person_search
        : (isLandscape ? Icons.landscape : Icons.person_off_outlined);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CaptureReadinessBadge extends StatelessWidget {
  const _CaptureReadinessBadge({
    required this.readiness,
    required this.autoCaptureSeconds,
  });

  final ReadinessState readiness;
  final int autoCaptureSeconds;

  @override
  Widget build(BuildContext context) {
    final bool isCountdown = autoCaptureSeconds > 0;

    final (String text, Color color, IconData icon) = isCountdown
        ? (
            'AUTO CAPTURE IN ${autoCaptureSeconds}s',
            YoPAPColors.gold,
            Icons.shutter_speed,
          )
        : switch (readiness) {
            ReadinessState.ready => (
                'READY TO CAPTURE',
                YoPAPColors.gold,
                Icons.camera_enhance,
              ),
            ReadinessState.adjusting => (
                'ADJUSTING...',
                YoPAPColors.textSecondary,
                Icons.tune,
              ),
            ReadinessState.notReady => (
                'NOT READY',
                YoPAPColors.error,
                Icons.cancel_outlined,
              ),
          };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

class _DirectionArrows extends StatelessWidget {
  const _DirectionArrows({required this.direction});

  final AxisDirection direction;

  @override
  Widget build(BuildContext context) {
    final icon = switch (direction) {
      AxisDirection.up => Icons.arrow_upward,
      AxisDirection.down => Icons.arrow_downward,
      AxisDirection.left => Icons.arrow_back,
      AxisDirection.right => Icons.arrow_forward,
    };

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: YoPAPColors.gold, size: 28),
        const SizedBox(height: 8),
        const Icon(Icons.person_pin_outlined,
            color: YoPAPColors.gold, size: 32),
      ],
    );
  }
}

class _CameraViewfinder extends StatelessWidget {
  const _CameraViewfinder({
    required this.controller,
    required this.isInitialized,
    required this.error,
    required this.pulseAnim,
  });

  final CameraController? controller;
  final bool isInitialized;
  final String? error;
  final Animation<double> pulseAnim;

  @override
  Widget build(BuildContext context) {
    if (!isInitialized || controller == null) {
      return Container(
        color: const Color(0xFF0A0A12),
        child: Center(
          child: error != null
              ? Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.videocam_off_outlined,
                          color: YoPAPColors.textMuted, size: 48),
                      const SizedBox(height: 12),
                      Text(
                        error!,
                        style: const TextStyle(color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              : const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: YoPAPColors.gold),
                    SizedBox(height: 16),
                    Text(
                      'Initializing Camera...',
                      style: TextStyle(
                        color: YoPAPColors.textSecondary,
                        fontSize: 14,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
        ),
      );
    }

    // Proportional preview scaling preserving native camera geometry
    final previewSize = controller!.value.previewSize ?? const Size(1920, 1080);
    // On Android, previewSize is landscape (width > height), so portrait width = height, height = width
    final double previewWidth = previewSize.height;
    final double previewHeight = previewSize.width;

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: previewWidth,
              height: previewHeight,
              child: CameraPreview(controller!),
            ),
          ),

        // Composition Grid & Guides Overlay
        CustomPaint(painter: _GridPainter()),
        Center(
          child: AnimatedBuilder(
            animation: pulseAnim,
            builder: (_, _) => Opacity(
              opacity: pulseAnim.value * 0.25,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  border: Border.all(color: YoPAPColors.gold, width: 1),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
        ],
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..strokeWidth = 0.5;
    for (int i = 1; i < 3; i++) {
      final x = size.width * i / 3;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.selectedStyle,
    required this.styles,
    required this.voiceEnabled,
    required this.autoCaptureEnabled,
    required this.flashMode,
    required this.hasMultipleCameras,
    required this.onStyleChanged,
    required this.onVoiceToggle,
    required this.onAutoCaptureToggle,
    required this.onFlashToggle,
    required this.onSwitchCamera,
    required this.onSettings,
    required this.onBack,
  });

  final String selectedStyle;
  final List<String> styles;
  final bool voiceEnabled;
  final bool autoCaptureEnabled;
  final FlashMode flashMode;
  final bool hasMultipleCameras;
  final ValueChanged<String> onStyleChanged;
  final VoidCallback onVoiceToggle;
  final VoidCallback onAutoCaptureToggle;
  final VoidCallback onFlashToggle;
  final VoidCallback onSwitchCamera;
  final VoidCallback onSettings;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final flashIcon = switch (flashMode) {
      FlashMode.off => Icons.flash_off,
      FlashMode.auto => Icons.flash_auto,
      FlashMode.always || FlashMode.torch => Icons.flash_on,
    };

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.75),
              Colors.transparent,
            ],
          ),
        ),
        child: Row(
          children: [
            // Back
            IconButton(
              tooltip: 'Go back',
              icon: const Icon(Icons.arrow_back_ios_new,
                  color: Colors.white, size: 20),
              onPressed: onBack,
            ),
            // Style selector
            GestureDetector(
              onTap: () => _pickStyle(context),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: YoPAPColors.gold.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      selectedStyle,
                      style: const TextStyle(
                        color: YoPAPColors.gold,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.expand_more,
                        color: YoPAPColors.gold, size: 16),
                  ],
                ),
              ),
            ),
            const Spacer(),
            // Auto Capture toggle
            IconButton(
              tooltip: 'Auto capture toggle',
              icon: Icon(
                autoCaptureEnabled
                    ? Icons.center_focus_strong
                    : Icons.center_focus_weak,
                color: autoCaptureEnabled
                    ? YoPAPColors.gold
                    : YoPAPColors.textMuted,
                size: 22,
              ),
              onPressed: onAutoCaptureToggle,
            ),
            // Flash toggle
            IconButton(
              tooltip: 'Flash mode',
              icon: Icon(
                flashIcon,
                color: flashMode == FlashMode.off
                    ? YoPAPColors.textSecondary
                    : YoPAPColors.gold,
                size: 22,
              ),
              onPressed: onFlashToggle,
            ),
            // Switch camera button
            IconButton(
              tooltip: 'Switch camera',
              icon: Icon(
                Icons.flip_camera_android,
                color: hasMultipleCameras
                    ? YoPAPColors.gold
                    : YoPAPColors.textMuted,
                size: 22,
              ),
              onPressed: onSwitchCamera,
            ),
            // Voice toggle
            IconButton(
              tooltip: 'Voice guidance toggle',
              icon: Icon(
                voiceEnabled ? Icons.mic : Icons.mic_off,
                color:
                    voiceEnabled ? YoPAPColors.gold : YoPAPColors.textSecondary,
                size: 22,
              ),
              onPressed: onVoiceToggle,
            ),
            // Settings
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.settings_outlined,
                  color: Colors.white, size: 22),
              onPressed: onSettings,
            ),
          ],
        ),
      ),
    );
  }

  void _pickStyle(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: YoPAPColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: YoPAPColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          ...styles.map(
            (s) => ListTile(
              title: Text(s,
                  style: YoPAPTextStyles.titleMedium.copyWith(
                    color: s == selectedStyle
                        ? YoPAPColors.gold
                        : YoPAPColors.textPrimary,
                  )),
              trailing: s == selectedStyle
                  ? const Icon(Icons.check, color: YoPAPColors.gold)
                  : null,
              onTap: () {
                onStyleChanged(s);
                Navigator.pop(context);
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _BottomShutterBar extends StatelessWidget {
  const _BottomShutterBar({
    required this.onShutter,
    required this.selectedStyle,
    required this.isCapturing,
    required this.isRealAnalysis,
    required this.autoCaptureEnabled,
  });

  final VoidCallback onShutter;
  final String selectedStyle;
  final bool isCapturing;
  final bool isRealAnalysis;
  final bool autoCaptureEnabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.black.withValues(alpha: 0.90),
            Colors.transparent,
          ],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // AI indicator
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: isRealAnalysis
                      ? YoPAPColors.success
                      : YoPAPColors.warning,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                autoCaptureEnabled ? 'Auto Mode' : 'Manual',
                style: YoPAPTextStyles.caption,
              ),
            ],
          ),
          const SizedBox(width: 40),
          // Shutter button
          GestureDetector(
            onTap: onShutter,
            child: Tooltip(
              message: 'Take photo',
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: YoPAPColors.gold, width: 2.5),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: isCapturing
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: CircularProgressIndicator(
                              color: YoPAPColors.gold,
                              strokeWidth: 3,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 40),
          // Style label
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.auto_awesome,
                  color: YoPAPColors.gold, size: 16),
              const SizedBox(height: 4),
              Text(selectedStyle, style: YoPAPTextStyles.caption),
            ],
          ),
        ],
      ),
    );
  }
}
