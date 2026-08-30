import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../widgets/ephemeral_media_picker_sheet.dart';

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
    this.color = Colors.white,
    this.backgroundColor = Colors.black54,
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

  EditorTool _activeTool = EditorTool.none;

  // Rotation & Flip
  int _rotationQuarterTurns = 0; // 0, 1, 2, 3
  double _fineAngle = 0.0; // -math.pi to math.pi
  bool _flipHorizontal = false;
  bool _flipVertical = false;

  // Cropping
  CropAspectRatio _cropRatio = CropAspectRatio.free;
  Rect _cropRect = const Rect.fromLTWH(0.05, 0.05, 0.9, 0.9);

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
    Color(0xFFE05A47), // Terracotta
    Colors.white,
    Colors.black,
    Color(0xFFFF3B30), // Red
    Color(0xFFFF9500), // Orange
    Color(0xFFFFCC00), // Yellow
    Color(0xFF34C759), // Green
    Color(0xFF007AFF), // Blue
    Color(0xFF5856D6), // Purple
    Color(0xFFFF2D55), // Pink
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
      _cropRect = const Rect.fromLTWH(0.05, 0.05, 0.9, 0.9);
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
      _cropRect = const Rect.fromLTWH(0.05, 0.05, 0.9, 0.9);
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
    final textController = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Text'),
        content: TextField(
          controller: textController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Enter annotation text...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, textController.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (text != null && text.isNotEmpty && mounted) {
      setState(() {
        _textAnnotations.add(
          TextAnnotation(
            text: text,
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

  Future<void> _exportAndSave() async {
    if (_decodedImage == null) return;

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
    final renderedImage = await picture.toImage(
      srcRect.width.toInt().clamp(100, 3000),
      srcRect.height.toInt().clamp(100, 3000),
    );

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
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    if (_isLoading || _decodedImage == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CupertinoActivityIndicator(color: Colors.white)),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // TOP BAR
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(CupertinoIcons.xmark, color: Colors.white),
                    tooltip: 'Cancel',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),

                  // Ephemeral View-Once / Timed Toggle
                  EphemeralMediaButton(
                    isViewOnce: _isViewOnce,
                    ephemeralSeconds: _ephemeralSeconds,
                    onTap: () {
                      EphemeralMediaPickerSheet.show(
                        context,
                        isViewOnce: _isViewOnce,
                        ephemeralSeconds: _ephemeralSeconds,
                        onSelected: (viewOnce, seconds) {
                          setState(() {
                            _isViewOnce = viewOnce;
                            _ephemeralSeconds = seconds;
                          });
                        },
                      );
                    },
                  ),
                  const SizedBox(width: 8),

                  // Undo & Redo
                  IconButton(
                    icon: const Icon(CupertinoIcons.arrow_uturn_left, color: Colors.white, size: 20),
                    tooltip: t.undo,
                    onPressed: (_drawingPaths.isNotEmpty || _textAnnotations.isNotEmpty)
                        ? _undo
                        : null,
                  ),
                  IconButton(
                    icon: const Icon(CupertinoIcons.arrow_uturn_right, color: Colors.white, size: 20),
                    tooltip: t.redo,
                    onPressed: _redoDrawingPaths.isNotEmpty ? _redo : null,
                  ),
                  IconButton(
                    icon: const Icon(CupertinoIcons.arrow_counterclockwise, color: Colors.white, size: 20),
                    tooltip: t.reset,
                    onPressed: _resetAll,
                  ),
                  const SizedBox(width: 4),

                  // Confirm / Save Button
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                    onPressed: _exportAndSave,
                    icon: const Icon(CupertinoIcons.checkmark_alt, size: 16),
                    label: Text(widget.isSentImage ? 'Confirm Edit' : 'Confirm'),
                  ),
                ],
              ),
            ),

            // CANVAS AREA
            Expanded(
              child: Center(
                child: ColorFiltered(
                  colorFilter: ColorFilter.matrix(_buildColorMatrix()),
                  child: AspectRatio(
                    aspectRatio: _getAspectRatioValue(),
                    child: RepaintBoundary(
                      key: _previewKey,
                      child: ClipRect(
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
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: _selectedTextIndex == index
                                            ? AppColors.primary
                                            : Colors.transparent,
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

                            // Interactive Crop Overlay Layer
                            if (_activeTool == EditorTool.crop)
                              _InteractiveCropOverlay(
                                cropRect: _cropRect,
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
            _buildToolControlsPanel(t, theme),

            // BOTTOM TOOLBAR TABS
            Container(
              color: const Color(0xFF141414),
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _ToolButton(
                    icon: CupertinoIcons.crop,
                    label: t.crop,
                    isActive: _activeTool == EditorTool.crop,
                    onTap: () => setState(() => _activeTool = _activeTool == EditorTool.crop ? EditorTool.none : EditorTool.crop),
                  ),
                  _ToolButton(
                    icon: CupertinoIcons.rotate_right,
                    label: t.rotate,
                    isActive: _activeTool == EditorTool.rotate,
                    onTap: () => setState(() => _activeTool = _activeTool == EditorTool.rotate ? EditorTool.none : EditorTool.rotate),
                  ),
                  _ToolButton(
                    icon: CupertinoIcons.pencil_outline,
                    label: t.draw,
                    isActive: _activeTool == EditorTool.draw,
                    onTap: () => setState(() => _activeTool = _activeTool == EditorTool.draw ? EditorTool.none : EditorTool.draw),
                  ),
                  _ToolButton(
                    icon: CupertinoIcons.textbox,
                    label: t.addText,
                    isActive: _activeTool == EditorTool.text,
                    onTap: () {
                      setState(() => _activeTool = EditorTool.text);
                      _addTextAnnotation();
                    },
                  ),
                  _ToolButton(
                    icon: CupertinoIcons.slider_horizontal_3,
                    label: t.adjustments,
                    isActive: _activeTool == EditorTool.adjust,
                    onTap: () => setState(() => _activeTool = _activeTool == EditorTool.adjust ? EditorTool.none : EditorTool.adjust),
                  ),
                ],
              ),
            ),
          ],
        ),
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
        color: Colors.black87,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
            const SizedBox(width: 8),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              ),
              onPressed: _applyCrop,
              icon: const Icon(CupertinoIcons.checkmark, size: 14),
              label: const Text('Apply', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }

    if (_activeTool == EditorTool.rotate) {
      return Container(
        color: Colors.black87,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  icon: const Icon(CupertinoIcons.rotate_left, color: Colors.white),
                  tooltip: '90° Left',
                  onPressed: () => setState(() => _rotationQuarterTurns = (_rotationQuarterTurns - 1) % 4),
                ),
                IconButton(
                  icon: const Icon(CupertinoIcons.rotate_right, color: Colors.white),
                  tooltip: '90° Right',
                  onPressed: () => setState(() => _rotationQuarterTurns = (_rotationQuarterTurns + 1) % 4),
                ),
                IconButton(
                  icon: const Icon(Icons.flip, color: Colors.white),
                  tooltip: t.flipHorizontal,
                  onPressed: () => setState(() => _flipHorizontal = !_flipHorizontal),
                ),
                IconButton(
                  icon: const Icon(Icons.flip, color: Colors.white),
                  tooltip: t.flipVertical,
                  onPressed: () => setState(() => _flipVertical = !_flipVertical),
                ),
              ],
            ),
            Row(
              children: [
                const Icon(CupertinoIcons.compass, color: Colors.white70, size: 16),
                const SizedBox(width: 8),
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
      );
    }

    if (_activeTool == EditorTool.draw) {
      return Container(
        color: Colors.black87,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Pen styles
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _StyleChip(label: t.pen, isSelected: _selectedPenStyle == PenStyle.pen, onSelect: () => setState(() => _selectedPenStyle = PenStyle.pen)),
                _StyleChip(label: t.pencil, isSelected: _selectedPenStyle == PenStyle.pencil, onSelect: () => setState(() => _selectedPenStyle = PenStyle.pencil)),
                _StyleChip(label: t.brush, isSelected: _selectedPenStyle == PenStyle.brush, onSelect: () => setState(() => _selectedPenStyle = PenStyle.brush)),
                _StyleChip(label: t.highlighter, isSelected: _selectedPenStyle == PenStyle.highlighter, onSelect: () => setState(() => _selectedPenStyle = PenStyle.highlighter)),
              ],
            ),
            const SizedBox(height: 8),
            // Color palette
            SizedBox(
              height: 32,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                itemCount: _palette.length,
                itemBuilder: (ctx, i) {
                  final c = _palette[i];
                  return GestureDetector(
                    onTap: () => setState(() => _selectedColor = c),
                    child: Container(
                      width: 28,
                      height: 28,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _selectedColor == c ? Colors.white : Colors.white24,
                          width: _selectedColor == c ? 2.5 : 1,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(CupertinoIcons.circle_fill, size: 10, color: Colors.white70),
                Expanded(
                  child: Slider(
                    value: _strokeWidth,
                    min: 1.0,
                    max: 20.0,
                    activeColor: _selectedColor,
                    onChanged: (v) => setState(() => _strokeWidth = v),
                  ),
                ),
                const Icon(CupertinoIcons.circle_fill, size: 18, color: Colors.white70),
              ],
            ),
          ],
        ),
      );
    }

    if (_activeTool == EditorTool.adjust) {
      return Container(
        color: Colors.black87,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _AdjustmentSlider(label: t.exposure, value: _exposure, onChanged: (v) => setState(() => _exposure = v)),
            _AdjustmentSlider(label: t.contrast, value: _contrast, onChanged: (v) => setState(() => _contrast = v)),
            _AdjustmentSlider(label: t.saturation, value: _saturation, onChanged: (v) => setState(() => _saturation = v)),
            _AdjustmentSlider(label: t.warmth, value: _warmth, onChanged: (v) => setState(() => _warmth = v)),
          ],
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

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isActive ? AppColors.primary : Colors.white70,
            size: 22,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isActive ? AppColors.primary : Colors.white70,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}

class _AspectChip extends StatelessWidget {
  const _AspectChip({required this.label, required this.isSelected, required this.onSelect});

  final String label;
  final bool isSelected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onSelect,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.white12,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _StyleChip extends StatelessWidget {
  const _StyleChip({required this.label, required this.isSelected, required this.onSelect});

  final String label;
  final bool isSelected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onSelect,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.white12,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _AdjustmentSlider extends StatelessWidget {
  const _AdjustmentSlider({required this.label, required this.value, required this.onChanged});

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
            style: const TextStyle(color: Colors.white70, fontSize: 11),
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
          width: 32,
          child: Text(
            '${value.toInt()}',
            style: const TextStyle(color: Colors.white, fontSize: 11),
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

class _InteractiveCropOverlay extends StatelessWidget {
  const _InteractiveCropOverlay({
    required this.cropRect,
    required this.onCropChanged,
  });

  final Rect cropRect;
  final ValueChanged<Rect> onCropChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        final leftPx = cropRect.left * w;
        final topPx = cropRect.top * h;
        final widthPx = cropRect.width * w;
        final heightPx = cropRect.height * h;
        final rightPx = leftPx + widthPx;
        final bottomPx = topPx + heightPx;

        const handleHitSize = 40.0;
        const cornerSize = 22.0;
        const cornerStroke = 3.5;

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

            // Center Drag Box (Pan the entire crop window)
            Positioned(
              left: leftPx + 16,
              top: topPx + 16,
              width: (widthPx - 32).clamp(10.0, w),
              height: (heightPx - 32).clamp(10.0, h),
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanUpdate: (details) {
                  final dx = details.delta.dx / w;
                  final dy = details.delta.dy / h;
                  var newLeft = cropRect.left + dx;
                  var newTop = cropRect.top + dy;
                  if (newLeft < 0) newLeft = 0;
                  if (newTop < 0) newTop = 0;
                  if (newLeft + cropRect.width > 1.0) {
                    newLeft = 1.0 - cropRect.width;
                  }
                  if (newTop + cropRect.height > 1.0) {
                    newTop = 1.0 - cropRect.height;
                  }
                  onCropChanged(
                    Rect.fromLTWH(
                      newLeft,
                      newTop,
                      cropRect.width,
                      cropRect.height,
                    ),
                  );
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
                onPanUpdate: (details) {
                  final dx = details.delta.dx / w;
                  final dy = details.delta.dy / h;
                  final newLeft = (cropRect.left + dx).clamp(
                    0.0,
                    cropRect.right - 0.15,
                  );
                  final newTop = (cropRect.top + dy).clamp(
                    0.0,
                    cropRect.bottom - 0.15,
                  );
                  onCropChanged(
                    Rect.fromLTRB(
                      newLeft,
                      newTop,
                      cropRect.right,
                      cropRect.bottom,
                    ),
                  );
                },
                child: Center(
                  child: Container(
                    width: cornerSize,
                    height: cornerSize,
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: Colors.white,
                          width: cornerStroke,
                        ),
                        left: BorderSide(
                          color: Colors.white,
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
                onPanUpdate: (details) {
                  final dx = details.delta.dx / w;
                  final dy = details.delta.dy / h;
                  final newRight = (cropRect.right + dx).clamp(
                    cropRect.left + 0.15,
                    1.0,
                  );
                  final newTop = (cropRect.top + dy).clamp(
                    0.0,
                    cropRect.bottom - 0.15,
                  );
                  onCropChanged(
                    Rect.fromLTRB(
                      cropRect.left,
                      newTop,
                      newRight,
                      cropRect.bottom,
                    ),
                  );
                },
                child: Center(
                  child: Container(
                    width: cornerSize,
                    height: cornerSize,
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: Colors.white,
                          width: cornerStroke,
                        ),
                        right: BorderSide(
                          color: Colors.white,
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
                onPanUpdate: (details) {
                  final dx = details.delta.dx / w;
                  final dy = details.delta.dy / h;
                  final newLeft = (cropRect.left + dx).clamp(
                    0.0,
                    cropRect.right - 0.15,
                  );
                  final newBottom = (cropRect.bottom + dy).clamp(
                    cropRect.top + 0.15,
                    1.0,
                  );
                  onCropChanged(
                    Rect.fromLTRB(
                      newLeft,
                      cropRect.top,
                      cropRect.right,
                      newBottom,
                    ),
                  );
                },
                child: Center(
                  child: Container(
                    width: cornerSize,
                    height: cornerSize,
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: Colors.white,
                          width: cornerStroke,
                        ),
                        left: BorderSide(
                          color: Colors.white,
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
                onPanUpdate: (details) {
                  final dx = details.delta.dx / w;
                  final dy = details.delta.dy / h;
                  final newRight = (cropRect.right + dx).clamp(
                    cropRect.left + 0.15,
                    1.0,
                  );
                  final newBottom = (cropRect.bottom + dy).clamp(
                    cropRect.top + 0.15,
                    1.0,
                  );
                  onCropChanged(
                    Rect.fromLTRB(
                      cropRect.left,
                      cropRect.top,
                      newRight,
                      newBottom,
                    ),
                  );
                },
                child: Center(
                  child: Container(
                    width: cornerSize,
                    height: cornerSize,
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: Colors.white,
                          width: cornerStroke,
                        ),
                        right: BorderSide(
                          color: Colors.white,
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
    final bgPaint = Paint()..color = Colors.black.withValues(alpha: 0.55);
    final borderPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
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
