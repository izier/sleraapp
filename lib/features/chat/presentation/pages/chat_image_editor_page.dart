import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/modals/slera_text_input_dialog.dart';

enum EditorTool { none, crop, rotate, draw, text, adjust }

enum PenStyle { pen, pencil, brush, highlighter }

enum CropAspectRatio { free, square, fourThree, sixteenNine, nineSixteen }

class DrawingPoint {
  const DrawingPoint({
    required this.offset,
    required this.color,
    required this.strokeWidth,
    required this.style,
  });

  final Offset offset;
  final Color color;
  final double strokeWidth;
  final PenStyle style;
}

class TextAnnotation {
  TextAnnotation({
    required this.text,
    required this.position,
    this.color = AppColors.textOnDark,
    this.backgroundColor = AppColors.overlayMid,
    this.fontSize = 20.0,
  });

  String text;
  Offset position;
  Color color;
  Color backgroundColor;
  double fontSize;
}

class EditedImageResult {
  const EditedImageResult({
    required this.filePath,
    this.originalFilePath,
    this.isViewOnce = false,
    this.ephemeralSeconds,
  });

  final String filePath;
  final String? originalFilePath;
  final bool isViewOnce;
  final int? ephemeralSeconds;
}

class ChatImageEditorPage extends StatefulWidget {
  const ChatImageEditorPage({
    super.key,
    required this.imageFile,
    this.isSentImage = false,
    this.initialIsViewOnce = false,
    this.initialEphemeralSeconds,
  });

  final File imageFile;
  final bool isSentImage;
  final bool initialIsViewOnce;
  final int? initialEphemeralSeconds;

  @override
  State<ChatImageEditorPage> createState() => _ChatImageEditorPageState();
}

class _ChatImageEditorPageState extends State<ChatImageEditorPage> {
  ui.Image? _originalImage;
  ui.Image? _decodedImage;
  final List<ui.Image> _imageHistory = [];
  bool _isLoading = true;
  bool _isExporting = false;

  EditorTool _activeTool = EditorTool.none;

  // Rotation & Flip
  int _rotationQuarterTurns = 0; // 0, 1, 2, 3
  double _fineAngle = 0.0; // -math.pi to math.pi
  bool _flipHorizontal = false;
  bool _flipVertical = false;

  // Cropping
  CropAspectRatio _cropRatio = CropAspectRatio.free;
  Rect _cropRect = const Rect.fromLTWH(0.0, 0.0, 1.0, 1.0);

  // Drawing
  final List<List<DrawingPoint>> _drawingPaths = [];
  final List<List<DrawingPoint>> _redoDrawingPaths = [];
  List<DrawingPoint> _currentPath = [];
  Color _selectedColor = AppColors.primary;
  double _strokeWidth = 4.0;
  PenStyle _selectedPenStyle = PenStyle.pen;

  // Text Annotations
  final List<TextAnnotation> _textAnnotations = [];
  int? _selectedTextIndex;

  // Adjustments (-100 to 100)
  double _exposure = 0.0;
  double _contrast = 0.0;
  double _saturation = 0.0;
  double _warmth = 0.0;

  // View-Once & Timed options
  bool _isViewOnce = false;
  int? _ephemeralSeconds;

  final GlobalKey _previewKey = GlobalKey();

  final List<Color> _palette = const [
    AppColors.drawingTerracotta,
    AppColors.textOnDark,
    AppColors.bgDark,
    AppColors.drawingRed,
    AppColors.drawingOrange,
    AppColors.drawingYellow,
    AppColors.drawingGreen,
    AppColors.drawingBlue,
    AppColors.drawingPurple,
    AppColors.drawingPink,
  ];

  @override
  void initState() {
    super.initState();
    _isViewOnce = widget.initialIsViewOnce;
    _ephemeralSeconds = widget.initialEphemeralSeconds;
    _loadImage();
  }

  Future<void> _loadImage() async {
    final bytes = await widget.imageFile.readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    if (mounted) {
      setState(() {
        _originalImage = frame.image;
        _decodedImage = frame.image;
        _isLoading = false;
      });
    }
  }

  Future<void> _applyCrop() async {
    if (_decodedImage == null) return;
    final imgW = _decodedImage!.width.toDouble();
    final imgH = _decodedImage!.height.toDouble();
    final srcRect = Rect.fromLTWH(
      _cropRect.left * imgW,
      _cropRect.top * imgH,
      _cropRect.width * imgW,
      _cropRect.height * imgH,
    );
    final dstRect = Rect.fromLTWH(0, 0, srcRect.width, srcRect.height);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawImageRect(_decodedImage!, srcRect, dstRect, Paint());
    final picture = recorder.endRecording();
    final newImg = await picture.toImage(
      srcRect.width.toInt().clamp(10, 4000),
      srcRect.height.toInt().clamp(10, 4000),
    );

    setState(() {
      _imageHistory.add(_decodedImage!);
      _decodedImage = newImg;
      _cropRect = const Rect.fromLTWH(0.0, 0.0, 1.0, 1.0);
      _activeTool = EditorTool.none;
    });
  }

  void _undo() {
    if (_activeTool == EditorTool.draw && _drawingPaths.isNotEmpty) {
      setState(() {
        _redoDrawingPaths.add(_drawingPaths.removeLast());
      });
    } else if (_activeTool == EditorTool.text && _textAnnotations.isNotEmpty) {
      setState(() {
        _textAnnotations.removeLast();
      });
    } else if (_imageHistory.isNotEmpty) {
      setState(() {
        _decodedImage = _imageHistory.removeLast();
      });
    }
  }

  void _redo() {
    if (_activeTool == EditorTool.draw && _redoDrawingPaths.isNotEmpty) {
      setState(() {
        _drawingPaths.add(_redoDrawingPaths.removeLast());
      });
    }
  }

  void _resetAll() {
    setState(() {
      _rotationQuarterTurns = 0;
      _fineAngle = 0.0;
      _flipHorizontal = false;
      _flipVertical = false;
      _cropRatio = CropAspectRatio.free;
      _cropRect = const Rect.fromLTWH(0.0, 0.0, 1.0, 1.0);
      _drawingPaths.clear();
      _redoDrawingPaths.clear();
      _textAnnotations.clear();
      _exposure = 0.0;
      _contrast = 0.0;
      _saturation = 0.0;
      _warmth = 0.0;
      _activeTool = EditorTool.none;
      if (_originalImage != null) {
        _decodedImage = _originalImage;
        _imageHistory.clear();
      }
    });
  }

  Future<void> _addTextAnnotation() async {
    final t = AppLocalizations.of(context)!;
    final text = await showSleraTextInputDialog(
      context,
      title: t.addAnnotationText,
      hintText: t.enterAnnotationHint,
      cancelLabel: t.cancel,
      confirmLabel: t.addMembersButton,
    );

    if (text != null && text.trim().isNotEmpty && mounted) {
      setState(() {
        _textAnnotations.add(
          TextAnnotation(
            text: text.trim(),
            position: const Offset(120, 200),
            color: _selectedColor,
          ),
        );
      });
    }
  }

  List<double> _buildColorMatrix() {
    // Exposure (-100 to 100 -> bias -0.5 to 0.5)
    final expBias = (_exposure / 200.0) * 255.0;

    // Contrast (-100 to 100 -> scale 0.5 to 1.5)
    final contrastScale = 1.0 + (_contrast / 100.0) * 0.8;
    final contrastOffset = 128.0 * (1.0 - contrastScale);

    // Saturation (-100 to 100)
    final s = 1.0 + (_saturation / 100.0);
    const lr = 0.2126;
    const lg = 0.7152;
    const lb = 0.0722;

    final rr = (1 - s) * lr + s;
    final rg = (1 - s) * lg;
    final rb = (1 - s) * lb;

    final gr = (1 - s) * lr;
    final gg = (1 - s) * lg + s;
    final gb = (1 - s) * lb;

    final br = (1 - s) * lr;
    final bg = (1 - s) * lg;
    final bb = (1 - s) * lb + s;

    // Warmth: boost red, reduce blue
    final warmR = (_warmth / 100.0) * 20.0;
    final warmB = -(_warmth / 100.0) * 20.0;

    return <double>[
      rr * contrastScale, rg * contrastScale, rb * contrastScale, 0, expBias + contrastOffset + warmR,
      gr * contrastScale, gg * contrastScale, gb * contrastScale, 0, expBias + contrastOffset,
      br * contrastScale, bg * contrastScale, bb * contrastScale, 0, expBias + contrastOffset + warmB,
      0, 0, 0, 1, 0,
    ];
  }

  bool get _hasModifications {
    final hasCrop = _imageHistory.isNotEmpty ||
        _cropRect.left > 0.001 ||
        _cropRect.top > 0.001 ||
        (_cropRect.width - 1.0).abs() > 0.001 ||
        (_cropRect.height - 1.0).abs() > 0.001;
    final hasRotation = _rotationQuarterTurns != 0 || _fineAngle.abs() > 0.001;
    final hasFlip = _flipHorizontal || _flipVertical;
    final hasDrawings = _drawingPaths.isNotEmpty;
    final hasText = _textAnnotations.isNotEmpty;
    final hasAdjustments = _exposure.abs() > 0.1 ||
        _contrast.abs() > 0.1 ||
        _saturation.abs() > 0.1 ||
        _warmth.abs() > 0.1;

    return hasCrop || hasRotation || hasFlip || hasDrawings || hasText || hasAdjustments;
  }

  Future<void> _exportAndSave() async {
    if (_decodedImage == null) return;

    // Instant Fast-Path: If user didn't make any edits, attach original file directly (0ms)!
    if (!_hasModifications) {
      if (mounted) {
        Navigator.of(context).pop(
          EditedImageResult(
            filePath: widget.imageFile.path,
            originalFilePath: widget.imageFile.path,
            isViewOnce: _isViewOnce,
            ephemeralSeconds: _ephemeralSeconds,
          ),
        );
      }
      return;
    }

    setState(() => _isExporting = true);

    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      final imgW = _decodedImage!.width.toDouble();
      final imgH = _decodedImage!.height.toDouble();

      // Source rect after cropping
      final srcRect = Rect.fromLTWH(
        _cropRect.left * imgW,
        _cropRect.top * imgH,
        _cropRect.width * imgW,
        _cropRect.height * imgH,
      );

      final dstRect = Rect.fromLTWH(0, 0, srcRect.width, srcRect.height);

      canvas.save();

      // Orientation transformations
      canvas.translate(dstRect.width / 2, dstRect.height / 2);
      canvas.rotate((_rotationQuarterTurns * math.pi / 2) + _fineAngle);
      canvas.scale(
        _flipHorizontal ? -1.0 : 1.0,
        _flipVertical ? -1.0 : 1.0,
      );
      canvas.translate(-dstRect.width / 2, -dstRect.height / 2);

      // Apply color filter matrix
      final paint = Paint()
        ..colorFilter = ColorFilter.matrix(_buildColorMatrix());

      canvas.drawImageRect(_decodedImage!, srcRect, dstRect, paint);
      canvas.restore();

      // Draw user annotations
      final scaleX = dstRect.width / (_previewKey.currentContext?.size?.width ?? dstRect.width);
      final scaleY = dstRect.height / (_previewKey.currentContext?.size?.height ?? dstRect.height);

      for (final path in _drawingPaths) {
        if (path.isEmpty) continue;
        final pathPaint = Paint()
          ..color = path.first.color.withValues(
            alpha: path.first.style == PenStyle.highlighter ? 0.35 : 1.0,
          )
          ..strokeWidth = path.first.strokeWidth * scaleX
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke;

        final p = Path()..moveTo(path.first.offset.dx * scaleX, path.first.offset.dy * scaleY);
        for (var i = 1; i < path.length; i++) {
          p.lineTo(path[i].offset.dx * scaleX, path[i].offset.dy * scaleY);
        }
        canvas.drawPath(p, pathPaint);
      }

      // Draw text stickers
      for (final textItem in _textAnnotations) {
        final textSpan = TextSpan(
          text: textItem.text,
          style: TextStyle(
            color: textItem.color,
            fontSize: textItem.fontSize * scaleX,
            fontWeight: FontWeight.bold,
            backgroundColor: textItem.backgroundColor,
          ),
        );
        final textPainter = TextPainter(
          text: textSpan,
          textDirection: TextDirection.ltr,
        )..layout();

        textPainter.paint(
          canvas,
          Offset(textItem.position.dx * scaleX, textItem.position.dy * scaleY),
        );
      }

      final picture = recorder.endRecording();
      final targetWidth = srcRect.width.toInt().clamp(100, 2048);
      final targetHeight = srcRect.height.toInt().clamp(100, 2048);
      final renderedImage = await picture.toImage(targetWidth, targetHeight);

      final byteData = await renderedImage.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final tempDir = await getTemporaryDirectory();
      final outPath = '${tempDir.path}/edited_${DateTime.now().millisecondsSinceEpoch}.png';
      final outFile = File(outPath);
      await outFile.writeAsBytes(byteData.buffer.asUint8List());

      if (mounted) {
        Navigator.of(context).pop(
          EditedImageResult(
            filePath: outPath,
            originalFilePath: widget.imageFile.path,
            isViewOnce: _isViewOnce,
            ephemeralSeconds: _ephemeralSeconds,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    if (_isLoading || _decodedImage == null) {
      return const Scaffold(
        backgroundColor: AppColors.bgDark,
        body: Center(child: AppleLoadingIndicator(color: AppColors.textOnDark)),
      );
    }

    final isMini = SleraBreakpoints.of(context).isMini;
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                // TOP BAR
                AdaptiveContentWidth(
                  maxWidth: 840,
                  padding: EdgeInsets.symmetric(
                    horizontal: isMini
                        ? AppSpacing.sm
                        : AppSpacing.screenPadding,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      SleraIconButton.tonal(
                        appIcon: AppIcons.close,
                        color: AppColors.overlayMid,
                        iconColor: AppColors.textOnDark,
                        tooltip: t.cancel,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Undo & Redo
                                SleraIconButton.tonal(
                                  size: SleraIconButtonSize.small,
                                  appIcon: AppIcons.undo,
                                  color: AppColors.overlayMid,
                                  iconColor: AppColors.textOnDark,
                                  tooltip: t.undo,
                                  onPressed:
                                      (_drawingPaths.isNotEmpty ||
                                          _textAnnotations.isNotEmpty ||
                                          _imageHistory.isNotEmpty)
                                      ? _undo
                                      : null,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                SleraIconButton.tonal(
                                  size: SleraIconButtonSize.small,
                                  appIcon: AppIcons.redo,
                                  color: AppColors.overlayMid,
                                  iconColor: AppColors.textOnDark,
                                  tooltip: t.redo,
                                  onPressed: _redoDrawingPaths.isNotEmpty
                                      ? _redo
                                      : null,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                SleraIconButton.tonal(
                                  size: SleraIconButtonSize.small,
                                  appIcon: AppIcons.refresh,
                                  color: AppColors.overlayMid,
                                  iconColor: AppColors.textOnDark,
                                  tooltip: t.reset,
                                  onPressed: _resetAll,
                                ),
                                const SizedBox(width: AppSpacing.sm),

                                // Confirm / Save Button
                                SleraButton.filled(
                                  size: SleraButtonSize.small,
                                  onPressed: _exportAndSave,
                                  icon: const AppIcon(
                                    AppIcons.check,
                                    size: 16,
                                    color: AppColors.textOnPrimary,
                                  ),
                                  label: widget.isSentImage
                                      ? 'Confirm Edit'
                                      : 'Confirm',
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

            // CANVAS AREA
            Expanded(
              child: AdaptiveContentWidth(
                maxWidth: 960,
                padding: EdgeInsets.symmetric(
                  horizontal: isMini ? AppSpacing.xs : AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Center(
                  child: ColorFiltered(
                  colorFilter: ColorFilter.matrix(_buildColorMatrix()),
                  child: AspectRatio(
                    aspectRatio: _getAspectRatioValue(),
                    child: RepaintBoundary(
                      key: _previewKey,
                      child: Stack(
                        clipBehavior: Clip.none,
                        fit: StackFit.expand,
                        children: [
                          ClipRect(
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                // Base Rotated & Flipped Image
                                Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.identity()
                                    ..rotateZ((_rotationQuarterTurns * math.pi / 2) + _fineAngle)
                                    ..multiply(
                                      Matrix4.diagonal3Values(
                                        _flipHorizontal ? -1.0 : 1.0,
                                        _flipVertical ? -1.0 : 1.0,
                                        1.0,
                                      ),
                                    ),
                                  child: RawImage(
                                    image: _decodedImage,
                                    fit: BoxFit.contain,
                                  ),
                                ),

                                // Interactive Drawing Layer
                                GestureDetector(
                                  onPanStart: (details) {
                                    if (_activeTool == EditorTool.draw) {
                                      setState(() {
                                        _currentPath = [
                                          DrawingPoint(
                                            offset: details.localPosition,
                                            color: _selectedColor,
                                            strokeWidth: _strokeWidth,
                                            style: _selectedPenStyle,
                                          ),
                                        ];
                                        _drawingPaths.add(_currentPath);
                                        _redoDrawingPaths.clear();
                                      });
                                    }
                                  },
                                  onPanUpdate: (details) {
                                    if (_activeTool == EditorTool.draw) {
                                      setState(() {
                                        _currentPath.add(
                                          DrawingPoint(
                                            offset: details.localPosition,
                                            color: _selectedColor,
                                            strokeWidth: _strokeWidth,
                                            style: _selectedPenStyle,
                                          ),
                                        );
                                      });
                                    }
                                  },
                                  child: CustomPaint(
                                    painter: _DrawingPainter(paths: _drawingPaths),
                                    size: Size.infinite,
                                  ),
                                ),

                                // Text Annotations Layer
                                ...List.generate(_textAnnotations.length, (index) {
                                  final item = _textAnnotations[index];
                                  return Positioned(
                                    left: item.position.dx,
                                    top: item.position.dy,
                                    child: GestureDetector(
                                      onPanUpdate: (details) {
                                        setState(() {
                                          item.position += details.delta;
                                        });
                                      },
                                      onTap: () {
                                        setState(() => _selectedTextIndex = index);
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: item.backgroundColor,
                                          borderRadius: AppRadius.smRadius,
                                          border: Border.all(
                                            color: _selectedTextIndex == index
                                                ? AppColors.primary
                                                : AppColors.transparent,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Text(
                                          item.text,
                                          style: TextStyle(
                                            color: item.color,
                                            fontSize: item.fontSize,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),

                          // Interactive Crop Overlay Layer (rendered outside ClipRect so corner brackets are not clipped)
                          if (_activeTool == EditorTool.crop)
                            _InteractiveCropOverlay(
                              cropRect: _cropRect,
                              cropRatio: _cropRatio,
                              onCropChanged: (newRect) {
                                setState(() => _cropRect = newRect);
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              ),
            ),

            // TOOL CONTROLS PANEL
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: math.max(140.0, screenHeight * 0.34),
              ),
              child: SingleChildScrollView(
                child: _buildToolControlsPanel(t, theme),
              ),
            ),

            // BOTTOM TOOLBAR TABS
            Container(
              width: double.infinity,
              color: AppColors.editorBarBg,
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: AdaptiveContentWidth(
                maxWidth: 680,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final buttons = [
                      _ToolButton(
                        icon: AppIcons.crop,
                        label: t.crop,
                        isActive: _activeTool == EditorTool.crop,
                        onTap: () => setState(
                          () => _activeTool = _activeTool == EditorTool.crop
                              ? EditorTool.none
                              : EditorTool.crop,
                        ),
                      ),
                      _ToolButton(
                        icon: AppIcons.rotateRight,
                        label: t.rotate,
                        isActive: _activeTool == EditorTool.rotate,
                        onTap: () => setState(
                          () => _activeTool = _activeTool == EditorTool.rotate
                              ? EditorTool.none
                              : EditorTool.rotate,
                        ),
                      ),
                      _ToolButton(
                        icon: AppIcons.edit,
                        label: t.draw,
                        isActive: _activeTool == EditorTool.draw,
                        onTap: () => setState(
                          () => _activeTool = _activeTool == EditorTool.draw
                              ? EditorTool.none
                              : EditorTool.draw,
                        ),
                      ),
                      _ToolButton(
                        icon: AppIcons.textbox,
                        label: t.addText,
                        isActive: _activeTool == EditorTool.text,
                        onTap: () {
                          setState(() => _activeTool = EditorTool.text);
                          _addTextAnnotation();
                        },
                      ),
                      _ToolButton(
                        icon: AppIcons.filter,
                        label: t.adjustments,
                        isActive: _activeTool == EditorTool.adjust,
                        onTap: () => setState(
                          () => _activeTool = _activeTool == EditorTool.adjust
                              ? EditorTool.none
                              : EditorTool.adjust,
                        ),
                      ),
                    ];

                    if (constraints.maxWidth < 400) {
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth: math.max(0.0, constraints.maxWidth - 16),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              for (final btn in buttons)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.xs,
                                  ),
                                  child: btn,
                                ),
                            ],
                          ),
                        ),
                      );
                    }

                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: buttons,
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      if (_isExporting)
        Container(
          color: AppColors.overlayMid,
          child: const Center(
            child: AppleLoadingIndicator.large(color: AppColors.textOnDark),
          ),
        ),
    ],
  ),
);
}

  void _setCropRatio(CropAspectRatio ratio) {
    setState(() {
      _cropRatio = ratio;
      if (_decodedImage == null) return;
      final imgW = _decodedImage!.width.toDouble();
      final imgH = _decodedImage!.height.toDouble();
      final imgAspect = imgW / imgH;

      double? targetAspect;
      switch (ratio) {
        case CropAspectRatio.square:
          targetAspect = 1.0;
          break;
        case CropAspectRatio.fourThree:
          targetAspect = 4.0 / 3.0;
          break;
        case CropAspectRatio.sixteenNine:
          targetAspect = 16.0 / 9.0;
          break;
        case CropAspectRatio.nineSixteen:
          targetAspect = 9.0 / 16.0;
          break;
        case CropAspectRatio.free:
          targetAspect = null;
          break;
      }

      if (targetAspect == null) {
        _cropRect = const Rect.fromLTWH(0.0, 0.0, 1.0, 1.0);
      } else {
        final normTargetAspect = targetAspect / imgAspect;
        if (normTargetAspect <= 1.0) {
          final normWidth = normTargetAspect;
          const normHeight = 1.0;
          final left = (1.0 - normWidth) / 2.0;
          _cropRect = Rect.fromLTWH(left.clamp(0.0, 1.0), 0.0, normWidth.clamp(0.15, 1.0), normHeight);
        } else {
          const normWidth = 1.0;
          final normHeight = 1.0 / normTargetAspect;
          final top = (1.0 - normHeight) / 2.0;
          _cropRect = Rect.fromLTWH(0.0, top.clamp(0.0, 1.0), normWidth, normHeight.clamp(0.15, 1.0));
        }
      }
    });
  }

  double _getAspectRatioValue() {
    if (_decodedImage == null) return 1.0;
    final imgW = _decodedImage!.width.toDouble();
    final imgH = _decodedImage!.height.toDouble();
    return imgW / imgH;
  }

  Widget _buildToolControlsPanel(AppLocalizations t, ThemeData theme) {
    if (_activeTool == EditorTool.crop) {
      return Container(
        width: double.infinity,
        color: AppColors.overlayDark,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: AdaptiveContentWidth(
          maxWidth: 720,
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  padding: const EdgeInsets.only(right: 8),
                  child: Row(
                    children: [
                      _AspectChip(label: t.freeCrop, isSelected: _cropRatio == CropAspectRatio.free, onSelect: () => _setCropRatio(CropAspectRatio.free)),
                      const SizedBox(width: 6),
                      _AspectChip(label: '1:1', isSelected: _cropRatio == CropAspectRatio.square, onSelect: () => _setCropRatio(CropAspectRatio.square)),
                      const SizedBox(width: 6),
                      _AspectChip(label: '4:3', isSelected: _cropRatio == CropAspectRatio.fourThree, onSelect: () => _setCropRatio(CropAspectRatio.fourThree)),
                      const SizedBox(width: 6),
                      _AspectChip(label: '16:9', isSelected: _cropRatio == CropAspectRatio.sixteenNine, onSelect: () => _setCropRatio(CropAspectRatio.sixteenNine)),
                      const SizedBox(width: 6),
                      _AspectChip(label: '9:16', isSelected: _cropRatio == CropAspectRatio.nineSixteen, onSelect: () => _setCropRatio(CropAspectRatio.nineSixteen)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SleraButton.filled(
                size: SleraButtonSize.small,
                onPressed: _applyCrop,
                icon: const AppIcon(
                  AppIcons.check,
                  size: 14,
                  color: AppColors.textOnPrimary,
                ),
                label: AppLocalizations.of(context)!.applyAction,
              ),
            ],
          ),
        ),
      );
    }

    if (_activeTool == EditorTool.rotate) {
      return Container(
        width: double.infinity,
        color: AppColors.overlayDark,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: AdaptiveContentWidth(
          maxWidth: 720,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  SleraIconButton.ghost(
                    appIcon: AppIcons.rotateLeft,
                    iconColor: AppColors.textOnDark,
                    tooltip: '90° Left',
                    onPressed: () => setState(() => _rotationQuarterTurns = (_rotationQuarterTurns - 1) % 4),
                  ),
                  SleraIconButton.ghost(
                    appIcon: AppIcons.rotateRight,
                    iconColor: AppColors.textOnDark,
                    tooltip: '90° Right',
                    onPressed: () => setState(() => _rotationQuarterTurns = (_rotationQuarterTurns + 1) % 4),
                  ),
                  SleraIconButton.ghost(
                    appIcon: AppIcons.flipHorizontal,
                    iconColor: AppColors.textOnDark,
                    tooltip: t.flipHorizontal,
                    onPressed: () => setState(() => _flipHorizontal = !_flipHorizontal),
                  ),
                  SleraIconButton.ghost(
                    appIcon: AppIcons.flipVertical,
                    iconColor: AppColors.textOnDark,
                    tooltip: t.flipVertical,
                    onPressed: () => setState(() => _flipVertical = !_flipVertical),
                  ),
                ],
              ),
              Row(
                children: [
                  const AppIcon(AppIcons.compass, color: AppColors.textSecondaryDark, size: 16),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Slider(
                      value: _fineAngle,
                      min: -math.pi / 4,
                      max: math.pi / 4,
                      activeColor: AppColors.primary,
                      onChanged: (val) => setState(() => _fineAngle = val),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    if (_activeTool == EditorTool.draw) {
      return Container(
        width: double.infinity,
        color: AppColors.overlayDark,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: AdaptiveContentWidth(
          maxWidth: 720,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Pen styles
              Center(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _StyleChip(label: t.pen, isSelected: _selectedPenStyle == PenStyle.pen, onSelect: () => setState(() => _selectedPenStyle = PenStyle.pen)),
                      const SizedBox(width: AppSpacing.xs),
                      _StyleChip(label: t.pencil, isSelected: _selectedPenStyle == PenStyle.pencil, onSelect: () => setState(() => _selectedPenStyle = PenStyle.pencil)),
                      const SizedBox(width: AppSpacing.xs),
                      _StyleChip(label: t.brush, isSelected: _selectedPenStyle == PenStyle.brush, onSelect: () => setState(() => _selectedPenStyle = PenStyle.brush)),
                      const SizedBox(width: AppSpacing.xs),
                      _StyleChip(label: t.highlighter, isSelected: _selectedPenStyle == PenStyle.highlighter, onSelect: () => setState(() => _selectedPenStyle = PenStyle.highlighter)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              // Color palette
              SizedBox(
                height: 32,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                  itemCount: _palette.length,
                  itemBuilder: (ctx, i) {
                    final c = _palette[i];
                    return GestureDetector(
                      onTap: () => setState(() => _selectedColor = c),
                      child: Container(
                        width: 28,
                        height: 28,
                        margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _selectedColor == c ? AppColors.textOnDark : AppColors.textOnDark.withValues(alpha: 0.24),
                            width: _selectedColor == c ? 2.5 : 1,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  const AppIcon(
                    AppIcons.circle,
                    selected: true,
                    size: 10,
                    color: AppColors.textSecondaryDark,
                  ),
                  Expanded(
                    child: Slider(
                      value: _strokeWidth,
                      min: 1.0,
                      max: 20.0,
                      activeColor: _selectedColor,
                      onChanged: (v) => setState(() => _strokeWidth = v),
                    ),
                  ),
                  const AppIcon(
                    AppIcons.circle,
                    selected: true,
                    size: 18,
                    color: AppColors.textSecondaryDark,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    if (_activeTool == EditorTool.adjust) {
      return Container(
        width: double.infinity,
        color: AppColors.overlayDark,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: AdaptiveContentWidth(
          maxWidth: 720,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _AdjustmentSlider(label: t.exposure, value: _exposure, onChanged: (v) => setState(() => _exposure = v)),
              _AdjustmentSlider(label: t.contrast, value: _contrast, onChanged: (v) => setState(() => _contrast = v)),
              _AdjustmentSlider(label: t.saturation, value: _saturation, onChanged: (v) => setState(() => _saturation = v)),
              _AdjustmentSlider(label: t.warmth, value: _warmth, onChanged: (v) => setState(() => _warmth = v)),
            ],
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final AppIconPair icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const activeColor = AppColors.primaryTextDark;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(
            icon,
            selected: isActive,
            color: isActive ? activeColor : AppColors.textSecondaryDark,
            size: AppIconSize.nav,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption2.copyWith(
              color: isActive ? activeColor : AppColors.textSecondaryDark,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}

class _AspectChip extends StatelessWidget {
  const _AspectChip({
    required this.label,
    required this.isSelected,
    required this.onSelect,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onSelect,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.base,
          vertical: AppSpacing.xs6,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary
              : AppColors.textOnDark.withValues(alpha: 0.12),
          borderRadius: AppRadius.pillRadius,
        ),
        child: Text(
          label,
          style: AppTypography.caption1.copyWith(
            color: AppColors.textOnDark,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _StyleChip extends StatelessWidget {
  const _StyleChip({
    required this.label,
    required this.isSelected,
    required this.onSelect,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onSelect,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.base,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary
              : AppColors.textOnDark.withValues(alpha: 0.12),
          borderRadius: AppRadius.pillRadius,
        ),
        child: Text(
          label,
          style: AppTypography.caption2.copyWith(
            color: AppColors.textOnDark,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _AdjustmentSlider extends StatelessWidget {
  const _AdjustmentSlider({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: AppTypography.caption2.copyWith(
              color: AppColors.textSecondaryDark,
            ),
          ),
        ),
        Expanded(
          child: Slider(
            value: value,
            min: -100,
            max: 100,
            activeColor: AppColors.primary,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 36,
          child: Text(
            '${value.toInt()}',
            style: AppTypography.caption2
                .copyWith(color: AppColors.textOnDark)
                .tabularFigures(),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}

class _DrawingPainter extends CustomPainter {
  const _DrawingPainter({required this.paths});

  final List<List<DrawingPoint>> paths;

  @override
  void paint(Canvas canvas, Size size) {
    for (final path in paths) {
      if (path.isEmpty) continue;
      final paint = Paint()
        ..color = path.first.color.withValues(
          alpha: path.first.style == PenStyle.highlighter ? 0.35 : 1.0,
        )
        ..strokeWidth = path.first.strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      final p = Path()..moveTo(path.first.offset.dx, path.first.offset.dy);
      for (var i = 1; i < path.length; i++) {
        p.lineTo(path[i].offset.dx, path[i].offset.dy);
      }
      canvas.drawPath(p, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DrawingPainter oldDelegate) => true;
}

class _InteractiveCropOverlay extends StatefulWidget {
  const _InteractiveCropOverlay({
    required this.cropRect,
    required this.cropRatio,
    required this.onCropChanged,
  });

  final Rect cropRect;
  final CropAspectRatio cropRatio;
  final ValueChanged<Rect> onCropChanged;

  @override
  State<_InteractiveCropOverlay> createState() => _InteractiveCropOverlayState();
}

class _InteractiveCropOverlayState extends State<_InteractiveCropOverlay> {
  Offset? _dragStartGlobal;
  Rect? _initialCropRect;
  Offset? _scaleStartFocal;

  double? _getTargetAspectRatio() {
    switch (widget.cropRatio) {
      case CropAspectRatio.square:
        return 1.0;
      case CropAspectRatio.fourThree:
        return 4.0 / 3.0;
      case CropAspectRatio.sixteenNine:
        return 16.0 / 9.0;
      case CropAspectRatio.nineSixteen:
        return 9.0 / 16.0;
      case CropAspectRatio.free:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        final leftPx = widget.cropRect.left * w;
        final topPx = widget.cropRect.top * h;
        final widthPx = widget.cropRect.width * w;
        final heightPx = widget.cropRect.height * h;
        final rightPx = leftPx + widthPx;
        final bottomPx = topPx + heightPx;

        const handleHitSize = 44.0;
        const cornerSize = 24.0;
        const cornerStroke = 3.5;

        final targetAspect = _getTargetAspectRatio();
        // In normalized [0..1] coordinates, normRatio = targetAspect * (h / w)
        final double? normRatio = targetAspect != null ? targetAspect * (h / w) : null;

        return Stack(
          fit: StackFit.expand,
          children: [
            // Dark scrim + 3x3 grid
            CustomPaint(
              painter: _CropScrimPainter(
                cropRect: Rect.fromLTWH(leftPx, topPx, widthPx, heightPx),
              ),
              size: Size(w, h),
            ),

            // Center Drag & Pinch-to-Zoom Box (Pan 1:1 and pinch to zoom in/out)
            Positioned(
              left: leftPx,
              top: topPx,
              width: widthPx.clamp(10.0, w),
              height: heightPx.clamp(10.0, h),
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onScaleStart: (details) {
                  _scaleStartFocal = details.localFocalPoint;
                  _initialCropRect = widget.cropRect;
                },
                onScaleUpdate: (details) {
                  if (_initialCropRect == null || _scaleStartFocal == null) return;
                  if (details.pointerCount > 1 || details.scale != 1.0) {
                    // Two-finger pinch gesture to zoom in and out
                    final scale = details.scale;
                    var newWidth = (_initialCropRect!.width * scale).clamp(0.15, 1.0);
                    var newHeight = (_initialCropRect!.height * scale).clamp(0.15, 1.0);

                    if (normRatio != null) {
                      if (newWidth / normRatio > 1.0) {
                        newWidth = normRatio;
                      }
                      newHeight = newWidth / normRatio;
                    }

                    final cx = _initialCropRect!.center.dx;
                    final cy = _initialCropRect!.center.dy;
                    final newLeft = (cx - newWidth / 2).clamp(0.0, 1.0 - newWidth);
                    final newTop = (cy - newHeight / 2).clamp(0.0, 1.0 - newHeight);

                    widget.onCropChanged(
                      Rect.fromLTWH(newLeft, newTop, newWidth, newHeight),
                    );
                  } else {
                    // Single-finger pan
                    final totalDx = (details.localFocalPoint.dx - _scaleStartFocal!.dx) / w;
                    final totalDy = (details.localFocalPoint.dy - _scaleStartFocal!.dy) / h;
                    final newLeft = (_initialCropRect!.left + totalDx).clamp(
                      0.0,
                      1.0 - _initialCropRect!.width,
                    );
                    final newTop = (_initialCropRect!.top + totalDy).clamp(
                      0.0,
                      1.0 - _initialCropRect!.height,
                    );
                    widget.onCropChanged(
                      Rect.fromLTWH(
                        newLeft,
                        newTop,
                        _initialCropRect!.width,
                        _initialCropRect!.height,
                      ),
                    );
                  }
                },
                onScaleEnd: (_) {
                  _scaleStartFocal = null;
                  _initialCropRect = null;
                },
              ),
            ),

            // Top-Left Corner
            Positioned(
              left: leftPx - handleHitSize / 2,
              top: topPx - handleHitSize / 2,
              width: handleHitSize,
              height: handleHitSize,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanStart: (details) {
                  _dragStartGlobal = details.globalPosition;
                  _initialCropRect = widget.cropRect;
                },
                onPanUpdate: (details) {
                  if (_dragStartGlobal == null || _initialCropRect == null) return;
                  final totalDx = (details.globalPosition.dx - _dragStartGlobal!.dx) / w;
                  final totalDy = (details.globalPosition.dy - _dragStartGlobal!.dy) / h;
                  final anchorRight = _initialCropRect!.right;
                  final anchorBottom = _initialCropRect!.bottom;

                  if (normRatio != null) {
                    final deltaWidth = (-totalDx + (-totalDy * normRatio)) / 2.0;
                    var newWidth = _initialCropRect!.width + deltaWidth;
                    final maxAllowedWidth = math.min(anchorRight, anchorBottom * normRatio);
                    newWidth = newWidth.clamp(
                      math.min(0.15, maxAllowedWidth),
                      maxAllowedWidth,
                    );
                    final newHeight = newWidth / normRatio;
                    final newLeft = anchorRight - newWidth;
                    final newTop = anchorBottom - newHeight;
                    widget.onCropChanged(Rect.fromLTRB(newLeft, newTop, anchorRight, anchorBottom));
                  } else {
                    final newLeft = (_initialCropRect!.left + totalDx).clamp(
                      0.0,
                      anchorRight - 0.15,
                    );
                    final newTop = (_initialCropRect!.top + totalDy).clamp(
                      0.0,
                      anchorBottom - 0.15,
                    );
                    widget.onCropChanged(Rect.fromLTRB(newLeft, newTop, anchorRight, anchorBottom));
                  }
                },
                onPanEnd: (_) {
                  _dragStartGlobal = null;
                  _initialCropRect = null;
                },
                onPanCancel: () {
                  _dragStartGlobal = null;
                  _initialCropRect = null;
                },
                child: Center(
                  child: Container(
                    width: cornerSize,
                    height: cornerSize,
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: AppColors.textOnDark,
                          width: cornerStroke,
                        ),
                        left: BorderSide(
                          color: AppColors.textOnDark,
                          width: cornerStroke,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Top-Right Corner
            Positioned(
              left: rightPx - handleHitSize / 2,
              top: topPx - handleHitSize / 2,
              width: handleHitSize,
              height: handleHitSize,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanStart: (details) {
                  _dragStartGlobal = details.globalPosition;
                  _initialCropRect = widget.cropRect;
                },
                onPanUpdate: (details) {
                  if (_dragStartGlobal == null || _initialCropRect == null) return;
                  final totalDx = (details.globalPosition.dx - _dragStartGlobal!.dx) / w;
                  final totalDy = (details.globalPosition.dy - _dragStartGlobal!.dy) / h;
                  final anchorLeft = _initialCropRect!.left;
                  final anchorBottom = _initialCropRect!.bottom;

                  if (normRatio != null) {
                    final deltaWidth = (totalDx + (-totalDy * normRatio)) / 2.0;
                    var newWidth = _initialCropRect!.width + deltaWidth;
                    final maxAllowedWidth = math.min(1.0 - anchorLeft, anchorBottom * normRatio);
                    newWidth = newWidth.clamp(
                      math.min(0.15, maxAllowedWidth),
                      maxAllowedWidth,
                    );
                    final newHeight = newWidth / normRatio;
                    final newRight = anchorLeft + newWidth;
                    final newTop = anchorBottom - newHeight;
                    widget.onCropChanged(Rect.fromLTRB(anchorLeft, newTop, newRight, anchorBottom));
                  } else {
                    final newRight = (_initialCropRect!.right + totalDx).clamp(
                      anchorLeft + 0.15,
                      1.0,
                    );
                    final newTop = (_initialCropRect!.top + totalDy).clamp(
                      0.0,
                      anchorBottom - 0.15,
                    );
                    widget.onCropChanged(Rect.fromLTRB(anchorLeft, newTop, newRight, anchorBottom));
                  }
                },
                onPanEnd: (_) {
                  _dragStartGlobal = null;
                  _initialCropRect = null;
                },
                onPanCancel: () {
                  _dragStartGlobal = null;
                  _initialCropRect = null;
                },
                child: Center(
                  child: Container(
                    width: cornerSize,
                    height: cornerSize,
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: AppColors.textOnDark,
                          width: cornerStroke,
                        ),
                        right: BorderSide(
                          color: AppColors.textOnDark,
                          width: cornerStroke,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Bottom-Left Corner
            Positioned(
              left: leftPx - handleHitSize / 2,
              top: bottomPx - handleHitSize / 2,
              width: handleHitSize,
              height: handleHitSize,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanStart: (details) {
                  _dragStartGlobal = details.globalPosition;
                  _initialCropRect = widget.cropRect;
                },
                onPanUpdate: (details) {
                  if (_dragStartGlobal == null || _initialCropRect == null) return;
                  final totalDx = (details.globalPosition.dx - _dragStartGlobal!.dx) / w;
                  final totalDy = (details.globalPosition.dy - _dragStartGlobal!.dy) / h;
                  final anchorRight = _initialCropRect!.right;
                  final anchorTop = _initialCropRect!.top;

                  if (normRatio != null) {
                    final deltaWidth = (-totalDx + (totalDy * normRatio)) / 2.0;
                    var newWidth = _initialCropRect!.width + deltaWidth;
                    final maxAllowedWidth = math.min(anchorRight, (1.0 - anchorTop) * normRatio);
                    newWidth = newWidth.clamp(
                      math.min(0.15, maxAllowedWidth),
                      maxAllowedWidth,
                    );
                    final newHeight = newWidth / normRatio;
                    final newLeft = anchorRight - newWidth;
                    final newBottom = anchorTop + newHeight;
                    widget.onCropChanged(Rect.fromLTRB(newLeft, anchorTop, anchorRight, newBottom));
                  } else {
                    final newLeft = (_initialCropRect!.left + totalDx).clamp(
                      0.0,
                      anchorRight - 0.15,
                    );
                    final newBottom = (_initialCropRect!.bottom + totalDy).clamp(
                      anchorTop + 0.15,
                      1.0,
                    );
                    widget.onCropChanged(Rect.fromLTRB(newLeft, anchorTop, anchorRight, newBottom));
                  }
                },
                onPanEnd: (_) {
                  _dragStartGlobal = null;
                  _initialCropRect = null;
                },
                onPanCancel: () {
                  _dragStartGlobal = null;
                  _initialCropRect = null;
                },
                child: Center(
                  child: Container(
                    width: cornerSize,
                    height: cornerSize,
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: AppColors.textOnDark,
                          width: cornerStroke,
                        ),
                        left: BorderSide(
                          color: AppColors.textOnDark,
                          width: cornerStroke,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Bottom-Right Corner
            Positioned(
              left: rightPx - handleHitSize / 2,
              top: bottomPx - handleHitSize / 2,
              width: handleHitSize,
              height: handleHitSize,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanStart: (details) {
                  _dragStartGlobal = details.globalPosition;
                  _initialCropRect = widget.cropRect;
                },
                onPanUpdate: (details) {
                  if (_dragStartGlobal == null || _initialCropRect == null) return;
                  final totalDx = (details.globalPosition.dx - _dragStartGlobal!.dx) / w;
                  final totalDy = (details.globalPosition.dy - _dragStartGlobal!.dy) / h;
                  final anchorLeft = _initialCropRect!.left;
                  final anchorTop = _initialCropRect!.top;

                  if (normRatio != null) {
                    final deltaWidth = (totalDx + (totalDy * normRatio)) / 2.0;
                    var newWidth = _initialCropRect!.width + deltaWidth;
                    final maxAllowedWidth = math.min(1.0 - anchorLeft, (1.0 - anchorTop) * normRatio);
                    newWidth = newWidth.clamp(
                      math.min(0.15, maxAllowedWidth),
                      maxAllowedWidth,
                    );
                    final newHeight = newWidth / normRatio;
                    final newRight = anchorLeft + newWidth;
                    final newBottom = anchorTop + newHeight;
                    widget.onCropChanged(Rect.fromLTRB(anchorLeft, anchorTop, newRight, newBottom));
                  } else {
                    final newRight = (_initialCropRect!.right + totalDx).clamp(
                      anchorLeft + 0.15,
                      1.0,
                    );
                    final newBottom = (_initialCropRect!.bottom + totalDy).clamp(
                      anchorTop + 0.15,
                      1.0,
                    );
                    widget.onCropChanged(Rect.fromLTRB(anchorLeft, anchorTop, newRight, newBottom));
                  }
                },
                onPanEnd: (_) {
                  _dragStartGlobal = null;
                  _initialCropRect = null;
                },
                onPanCancel: () {
                  _dragStartGlobal = null;
                  _initialCropRect = null;
                },
                child: Center(
                  child: Container(
                    width: cornerSize,
                    height: cornerSize,
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: AppColors.textOnDark,
                          width: cornerStroke,
                        ),
                        right: BorderSide(
                          color: AppColors.textOnDark,
                          width: cornerStroke,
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
  }
}

class _CropScrimPainter extends CustomPainter {
  const _CropScrimPainter({required this.cropRect});
  final Rect cropRect;

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = AppColors.overlayMid;
    final borderPaint = Paint()
      ..color = AppColors.textOnDark.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final gridPaint = Paint()
      ..color = AppColors.textOnDark.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Scrim path with cutout
    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRect(cropRect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, bgPaint);

    // Bounding Box
    canvas.drawRect(cropRect, borderPaint);

    // Rule of thirds grid lines
    final thirdW = cropRect.width / 3.0;
    final thirdH = cropRect.height / 3.0;

    canvas.drawLine(
      Offset(cropRect.left + thirdW, cropRect.top),
      Offset(cropRect.left + thirdW, cropRect.bottom),
      gridPaint,
    );
    canvas.drawLine(
      Offset(cropRect.left + thirdW * 2, cropRect.top),
      Offset(cropRect.left + thirdW * 2, cropRect.bottom),
      gridPaint,
    );
    canvas.drawLine(
      Offset(cropRect.left, cropRect.top + thirdH),
      Offset(cropRect.right, cropRect.top + thirdH),
      gridPaint,
    );
    canvas.drawLine(
      Offset(cropRect.left, cropRect.top + thirdH * 2),
      Offset(cropRect.right, cropRect.top + thirdH * 2),
      gridPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CropScrimPainter oldDelegate) =>
      oldDelegate.cropRect != cropRect;
}
