import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../l10n/app_localizations.dart';
import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../ds/slera_page_header.dart';
import '../buttons/slera_button.dart';
import '../buttons/slera_icon_button.dart';
import '../loading/apple_loading_indicator.dart';
import '../navigation/slera_back_button.dart';

class BarcodeScannerView extends StatefulWidget {
  const BarcodeScannerView({super.key, this.onBarcodeDetected});

  final ValueChanged<String>? onBarcodeDetected;

  @override
  State<BarcodeScannerView> createState() => _BarcodeScannerViewState();
}

class _BarcodeScannerViewState extends State<BarcodeScannerView>
    with SingleTickerProviderStateMixin {
  CameraController? _controller;
  final BarcodeScanner _barcodeScanner = BarcodeScanner();
  final TextEditingController _noCameraController = TextEditingController();
  final TextEditingController _desktopSimController = TextEditingController();
  bool _isProcessing = false;
  bool _canScan = true;
  bool _hasPoppedResult = false;

  // Permission & Error states
  PermissionStatus _permissionStatus = PermissionStatus.denied;
  bool _isPermissionChecked = false;
  bool _hasCamera = true;
  String? _errorMessage;
  bool _isFlashOn = false;

  // Animation controller for glowing scan line
  late AnimationController _animationController;
  late Animation<double> _scanPositionAnimation;

  static const _scanLineSweepDuration = Duration(milliseconds: 2400);

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: _scanLineSweepDuration,
    );
    _animationController.repeat(reverse: true);

    _scanPositionAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: AppAnimations.standard,
      ),
    );

    _checkPermissionAndInitialize();
  }

  Future<void> _checkPermissionAndInitialize() async {
    final bool isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    if (!isMobile) {
      setState(() {
        _permissionStatus = PermissionStatus.granted;
        _isPermissionChecked = true;
      });
      return;
    }

    try {
      final status = await Permission.camera.status;
      setState(() {
        _permissionStatus = status;
        _isPermissionChecked = true;
      });

      if (status.isGranted) {
        await _initializeCamera();
      } else if (status.isDenied || status.isRestricted) {
        final result = await Permission.camera.request();
        setState(() {
          _permissionStatus = result;
        });
        if (result.isGranted) {
          await _initializeCamera();
        }
      }
    } catch (e) {
      debugPrint('Error checking permission: $e');
      // If permission check fails (e.g., unsupported platform), proceed to try to init camera directly
      await _initializeCamera();
    }
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _hasCamera = false;
        });
        return;
      }

      _controller = CameraController(
        cameras.first,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );

      await _controller?.initialize();
      if (!mounted) return;

      _controller?.startImageStream(_processCameraImage);
      setState(() {});
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
      debugPrint('Error initializing camera: $e');
    }
  }

  void _processCameraImage(CameraImage image) async {
    if (_isProcessing || !_canScan) return;
    _isProcessing = true;

    try {
      final inputImage = _inputImageFromCameraImage(image);
      if (inputImage == null) return;

      final barcodes = await _barcodeScanner.processImage(inputImage);
      if (barcodes.isNotEmpty && _canScan) {
        final code = barcodes.first.displayValue;
        if (code != null && code.trim().isNotEmpty) {
          _canScan = false;
          HapticFeedback.mediumImpact();
          _emitBarcodeAndPop(code.trim());
        }
      }
    } catch (e) {
      debugPrint('Error processing image: $e');
    } finally {
      _isProcessing = false;
    }
  }

  InputImage? _inputImageFromCameraImage(CameraImage image) {
    final camera = _controller?.description;
    if (camera == null) return null;

    final sensorOrientation = camera.sensorOrientation;
    final rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;

    if (image.planes.isEmpty) return null;

    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    final metadata = InputImageMetadata(
      size: Size(image.width.toDouble(), image.height.toDouble()),
      rotation: rotation,
      format: format,
      bytesPerRow: image.planes[0].bytesPerRow,
    );

    return InputImage.fromBytes(bytes: bytes, metadata: metadata);
  }

  Future<void> _toggleFlash() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    try {
      if (_isFlashOn) {
        await _controller!.setFlashMode(FlashMode.off);
      } else {
        await _controller!.setFlashMode(FlashMode.torch);
      }
      setState(() {
        _isFlashOn = !_isFlashOn;
      });
    } catch (e) {
      debugPrint('Error setting flash mode: $e');
    }
  }

  void _emitBarcodeAndPop(String code) {
    if (_hasPoppedResult || !mounted) return;
    _hasPoppedResult = true;
    _canScan = false;
    widget.onBarcodeDetected?.call(code);
    Navigator.of(context).pop(code);
  }

  @override
  void dispose() {
    _canScan = false;
    _animationController.dispose();
    _noCameraController.dispose();
    _desktopSimController.dispose();
    _controller?.stopImageStream();
    _controller?.dispose();
    _barcodeScanner.close();
    super.dispose();
  }

  Widget _buildPermissionDeniedView(AppLocalizations t) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: SleraDesktopAppBar(
        title: '',
        glassColor: AppColors.overlayDark.withValues(alpha: 0.72),
        borderColor: AppColors.textOnDark.withValues(alpha: 0.16),
        foregroundColor: AppColors.textOnDark,
        leading: const SleraBackButton(color: AppColors.textOnDark),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.primarySurfaceDark,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.tonalBorderDark,
                      width: 1,
                    ),
                  ),
                  child: const AppIcon(
                    AppIcons.camera,
                    size: AppIconSize.hero,
                    color: AppColors.primaryTextDark,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                t.cameraPermissionRequired,
                textAlign: TextAlign.center,
                style: AppTypography.title2Emphasized.copyWith(
                  color: AppColors.textOnDark,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                t.cameraPermissionExplanation,
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondaryDark,
                ),
              ),
              const Spacer(),
              SleraButton.filled(
                label: t.grantPermission,
                width: double.infinity,
                onPressed: () async {
                  final result = await Permission.camera.request();
                  setState(() {
                    _permissionStatus = result;
                  });
                  if (result.isGranted) {
                    _initializeCamera();
                  }
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              SleraButton.ghost(
                label: t.openSettings,
                foregroundColor: AppColors.textSecondaryDark,
                width: double.infinity,
                onPressed: () => openAppSettings(),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoCameraView(AppLocalizations t) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.xl),
              const AppIcon(
                AppIcons.camera,
                selected: true,
                size: 64,
                color: AppColors.primary,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                t.cameraNoAvailableDescription,
                textAlign: TextAlign.center,
                style: AppTypography.title3Emphasized.copyWith(
                  color: AppColors.textOnDark,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                t.barcodeSimulationEmulatorHint,
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondaryDark,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              TextField(
                controller: _noCameraController,
                style: AppTypography.body.copyWith(color: AppColors.textOnDark),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.surfaceDark,
                  labelText: t.barcodeNumberFieldLabel,
                  labelStyle: AppTypography.footnote.copyWith(
                    color: AppColors.textSecondaryDark,
                  ),
                  enabledBorder: const OutlineInputBorder(
                    borderRadius: AppRadius.inputRadius,
                    borderSide: BorderSide(color: AppColors.borderDark),
                  ),
                  focusedBorder: const OutlineInputBorder(
                    borderRadius: AppRadius.inputRadius,
                    borderSide: BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: AppSpacing.lg),
              SleraButton.filled(
                label: t.simulateScan,
                width: double.infinity,
                onPressed: () {
                  final code = _noCameraController.text.trim();
                  if (code.isNotEmpty) {
                    _emitBarcodeAndPop(code);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              SleraButton.ghost(
                label: t.back,
                foregroundColor: AppColors.textSecondaryDark,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderControls(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Positioned(
      top: MediaQuery.paddingOf(context).top + AppSpacing.md,
      left: AppSpacing.screenPadding,
      right: AppSpacing.screenPadding,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Close button
          SleraIconButton.tonal(
            appIcon: AppIcons.close,
            tooltip: t.cancel,
            color: AppColors.overlayMid,
            iconColor: AppColors.textOnDark,
            onPressed: () => Navigator.of(context).pop(),
          ),
          // Title / indicator pill
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.overlayMid,
              borderRadius: AppRadius.pillRadius,
              border: Border.all(
                color: AppColors.overlaySubtleWhite,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: AppSpacing.sm,
                  height: AppSpacing.sm,
                  decoration: const BoxDecoration(
                    color: AppColors.successTextDark,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  t.scannerActive,
                  style: AppTypography.caption2Emphasized.copyWith(
                    color: AppColors.textOnDark,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
          // Flash toggle button
          SleraIconButton.tonal(
            appIcon: _isFlashOn ? AppIcons.flashOn : AppIcons.flashOff,
            selected: true,
            color: AppColors.overlayMid,
            iconColor: _isFlashOn ? AppColors.secondary : AppColors.textOnDark,
            onPressed: _toggleFlash,
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopSimulationView(AppLocalizations t) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: SleraDesktopAppBar(
        title: t.barcodeScannerSimulationMode,
        glassColor: AppColors.overlayDark.withValues(alpha: 0.72),
        borderColor: AppColors.textOnDark.withValues(alpha: 0.16),
        foregroundColor: AppColors.textOnDark,
        leading: const SleraBackButton(color: AppColors.textOnDark),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.primarySurfaceDark,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.tonalBorderDark,
                      width: 1,
                    ),
                  ),
                  child: const AppIcon(
                    AppIcons.laptop,
                    size: AppIconSize.hero,
                    color: AppColors.primaryTextDark,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                t.desktopWebBarcodeSimulation,
                textAlign: TextAlign.center,
                style: AppTypography.title2Emphasized.copyWith(
                  color: AppColors.textOnDark,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                t.cameraSupportedPhysicalDevicesOnly,
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondaryDark,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              TextField(
                controller: _desktopSimController,
                style: AppTypography.body.copyWith(color: AppColors.textOnDark),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.surfaceDark,
                  labelText: t.barcodeNumberFieldLabel,
                  labelStyle: AppTypography.footnote.copyWith(
                    color: AppColors.textSecondaryDark,
                  ),
                  enabledBorder: const OutlineInputBorder(
                    borderRadius: AppRadius.inputRadius,
                    borderSide: BorderSide(color: AppColors.borderDark),
                  ),
                  focusedBorder: const OutlineInputBorder(
                    borderRadius: AppRadius.inputRadius,
                    borderSide: BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: AppSpacing.lg),
              SleraButton.filled(
                label: t.simulateScannedProduct,
                width: double.infinity,
                onPressed: () {
                  final code = _desktopSimController.text.trim();
                  if (code.isNotEmpty) {
                    _emitBarcodeAndPop(code);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    final bool isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    if (!isMobile) {
      return _buildDesktopSimulationView(t);
    }

    if (!_isPermissionChecked) {
      return const Scaffold(
        backgroundColor: AppColors.bgDark,
        body: Center(child: AppleLoadingIndicator()),
      );
    }

    if (_permissionStatus == PermissionStatus.denied ||
        _permissionStatus == PermissionStatus.permanentlyDenied ||
        _permissionStatus == PermissionStatus.restricted) {
      return _buildPermissionDeniedView(t);
    }

    if (!_hasCamera) {
      return _buildNoCameraView(t);
    }

    if (_controller == null || !_controller!.value.isInitialized) {
      return Scaffold(
        backgroundColor: AppColors.bgDark,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const AppleLoadingIndicator(),
              if (_errorMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Text(
                    t.cameraErrorOccurred(_errorMessage ?? ''),
                    style: AppTypography.footnote.copyWith(
                      color: AppColors.errorTextDark,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final size = MediaQuery.sizeOf(context);
    final width = size.width;
    final height = size.height;
    final scanSize = width * 0.75;
    final left = (width - scanSize) / 2;
    final top = (height - scanSize) / 2;
    final scanRect = Rect.fromLTWH(left, top, scanSize, scanSize);

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Camera Preview
          CameraPreview(_controller!),

          // Transparent dim overlay with corner cutouts
          Positioned.fill(
            child: Container(
              decoration: ShapeDecoration(
                shape: _ScannerOverlayShape(
                  scanRect: scanRect,
                  overlayColor: AppColors.overlayDark,
                  cornerColor: AppColors.primary,
                  cornerWidth: 4.0,
                  cornerLength: 28.0,
                  borderRadius: AppRadius.md,
                ),
              ),
            ),
          ),

          // Glowing laser scanner line animation
          AnimatedBuilder(
            animation: _scanPositionAnimation,
            builder: (context, child) {
              return Positioned(
                left: left + 8,
                width: scanSize - 16,
                top: top + 8 + ((scanSize - 18) * _scanPositionAnimation.value),
                child: Container(
                  height: 2,
                  decoration: BoxDecoration(
                    borderRadius: AppRadius.pillRadius,
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withValues(alpha: 0.0),
                        AppColors.primary,
                        AppColors.primary.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          // Instructions at the bottom
          Positioned(
            left: AppSpacing.screenPadding,
            right: AppSpacing.screenPadding,
            top: top + scanSize + AppSpacing.lg,
            child: Text(
              t.barcodeScannerInstructions,
              textAlign: TextAlign.center,
              style: AppTypography.subheadline.copyWith(
                color: AppColors.textOnDark,
                shadows: [
                  const Shadow(
                    color: AppColors.overlayMid,
                    offset: Offset(0, 1),
                    blurRadius: 4,
                  ),
                ],
              ),
            ),
          ),

          // Sleek glassmorphic translucent pill controls
          _buildHeaderControls(context),
        ],
      ),
    );
  }
}

class _ScannerOverlayShape extends ShapeBorder {
  const _ScannerOverlayShape({
    required this.scanRect,
    this.overlayColor = AppColors.overlayMid,
    this.cornerColor = AppColors.textOnDark,
    this.cornerWidth = 4.0,
    this.cornerLength = 24.0,
    this.borderRadius = 12.0,
  });

  final Rect scanRect;
  final Color overlayColor;
  final Color cornerColor;
  final double cornerWidth;
  final double cornerLength;
  final double borderRadius;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => Path();

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    return Path()..addRect(rect);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final backgroundPaint = Paint()..color = overlayColor;
    final RRect scanRRect = RRect.fromRectAndRadius(
      scanRect,
      Radius.circular(borderRadius),
    );

    // Draw background overlay with cutout
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(rect),
        Path()..addRRect(scanRRect),
      ),
      backgroundPaint,
    );

    // Draw the 4 corner brackets
    final cornerPaint = Paint()
      ..color = cornerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = cornerWidth
      ..strokeCap = StrokeCap.round;

    final left = scanRect.left;
    final top = scanRect.top;
    final right = scanRect.right;
    final bottom = scanRect.bottom;
    final r = borderRadius;

    // Top-Left Corner
    canvas.drawPath(
      Path()
        ..moveTo(left + cornerLength, top)
        ..lineTo(left + r, top)
        ..arcToPoint(
          Offset(left, top + r),
          radius: Radius.circular(r),
          clockwise: false,
        )
        ..lineTo(left, top + cornerLength),
      cornerPaint,
    );

    // Top-Right Corner
    canvas.drawPath(
      Path()
        ..moveTo(right - cornerLength, top)
        ..lineTo(right - r, top)
        ..arcToPoint(
          Offset(right, top + r),
          radius: Radius.circular(r),
          clockwise: true,
        )
        ..lineTo(right, top + cornerLength),
      cornerPaint,
    );

    // Bottom-Left Corner
    canvas.drawPath(
      Path()
        ..moveTo(left + cornerLength, bottom)
        ..lineTo(left + r, bottom)
        ..arcToPoint(
          Offset(left, bottom - r),
          radius: Radius.circular(r),
          clockwise: true,
        )
        ..lineTo(left, bottom - cornerLength),
      cornerPaint,
    );

    // Bottom-Right Corner
    canvas.drawPath(
      Path()
        ..moveTo(right - cornerLength, bottom)
        ..lineTo(right - r, bottom)
        ..arcToPoint(
          Offset(right, bottom - r),
          radius: Radius.circular(r),
          clockwise: false,
        )
        ..lineTo(right, bottom - cornerLength),
      cornerPaint,
    );
  }

  @override
  ShapeBorder scale(double t) => this;
}
