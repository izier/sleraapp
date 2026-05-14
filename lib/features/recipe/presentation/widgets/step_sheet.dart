import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:image_picker/image_picker.dart';

import '../../../../../app/theme/tokens/app_spacing.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../domain/entities/step.dart';

class StepSheet extends StatefulWidget {
  const StepSheet({super.key, required this.t, required this.index, this.step});
  final AppLocalizations t;
  final int index;
  final Step? step;

  @override
  State<StepSheet> createState() => _StepSheetState();
}

class _StepSheetState extends State<StepSheet> {
  static const _maxDuration = Duration(hours: 23, minutes: 59, seconds: 59);

  final _formKey = GlobalKey<FormState>();
  final _instruction = TextEditingController();
  late final FixedExtentScrollController _hourController;
  late final FixedExtentScrollController _minuteController;
  late final FixedExtentScrollController _secondController;
  Duration _duration = Duration.zero;
  String? _imageUrl;
  String? _videoUrl;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final step = widget.step;
    if (step != null) {
      _instruction.text = step.instruction;
      _duration = Duration(seconds: step.duration ?? 0);
      if (_duration > _maxDuration) _duration = _maxDuration;
      _imageUrl = step.imageUrl;
      _videoUrl = step.videoUrl;
    }
    _initPickerControllers();
  }

  void _initPickerControllers() {
    final hours = _duration.inHours;
    final minutes = _duration.inMinutes % 60;
    final seconds = _duration.inSeconds % 60;
    _hourController = FixedExtentScrollController(initialItem: hours);
    _minuteController = FixedExtentScrollController(initialItem: minutes);
    _secondController = FixedExtentScrollController(initialItem: seconds);
  }

  @override
  void dispose() {
    _instruction.dispose();
    _hourController.dispose();
    _minuteController.dispose();
    _secondController.dispose();
    super.dispose();
  }

  void _setDuration({int? hours, int? minutes, int? seconds}) {
    final currentHours = hours ?? _duration.inHours;
    final currentMinutes = minutes ?? _duration.inMinutes % 60;
    final currentSeconds = seconds ?? _duration.inSeconds % 60;
    var next = Duration(
      hours: currentHours,
      minutes: currentMinutes,
      seconds: currentSeconds,
    );

    if (next > _maxDuration) next = _maxDuration;

    setState(() => _duration = next);
  }

  Future<void> _pickImage() async {
    final image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _imageUrl = image.path);
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    Navigator.of(context).pop(
      Step(
        index: widget.index,
        instruction: _instruction.text.trim(),
        duration: _duration.inSeconds == 0 ? null : _duration.inSeconds,
        imageUrl: _imageUrl,
        videoUrl: _videoUrl,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final viewInsets = MediaQuery.of(context).viewInsets;
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        AppSpacing.base,
        AppSpacing.screenPadding,
        AppSpacing.screenPadding + viewInsets.bottom,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.step == null ? t.addStep : t.editStep,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.base),
              if (_imageUrl != null) ...[
                Center(
                  child: Stack(
                    children: [
                      RecipeImage(
                        url: _imageUrl,
                        width: 160,
                        height: 120,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () => setState(() => _imageUrl = null),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              CupertinoIcons.xmark,
                              size: 12,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              TextFormField(
                controller: _instruction,
                autofocus: true,
                maxLines: 3,
                decoration: InputDecoration(labelText: t.instruction),
                validator: (value) => value == null || value.trim().isEmpty
                    ? t.errorEmptyInstruction
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      t.durationSeconds,
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: _pickImage,
                    icon: const Icon(CupertinoIcons.camera),
                    tooltip: 'Add Image',
                  ),
                  IconButton.filledTonal(
                    onPressed: _showVideoUrlPrompt,
                    icon: const Icon(CupertinoIcons.video_camera),
                    tooltip: 'Add Video URL',
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppSpacing.md),
                ),
                child: SizedBox(
                  height: 120,
                  child: Row(
                    children: [
                      _TimerColumn(
                        controller: _hourController,
                        itemCount: 24,
                        label: 'h',
                        onSelectedItemChanged: (value) =>
                            _setDuration(hours: value),
                      ),
                      _TimerColumn(
                        controller: _minuteController,
                        itemCount: 60,
                        label: 'm',
                        onSelectedItemChanged: (value) =>
                            _setDuration(minutes: value),
                      ),
                      _TimerColumn(
                        controller: _secondController,
                        itemCount: 60,
                        label: 's',
                        onSelectedItemChanged: (value) =>
                            _setDuration(seconds: value),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(t.cancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _submit,
                      child: Text(widget.step == null ? t.addStep : t.saveStep),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showVideoUrlPrompt() {
    final controller = TextEditingController(text: _videoUrl);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Step Video URL'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'https://...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(widget.t.cancel),
          ),
          TextButton(
            onPressed: () {
              setState(() => _videoUrl = controller.text.trim());
              Navigator.pop(context);
            },
            child: Text(widget.t.save),
          ),
        ],
      ),
    );
  }
}

class _TimerColumn extends StatelessWidget {
  const _TimerColumn({
    required this.controller,
    required this.itemCount,
    required this.label,
    required this.onSelectedItemChanged,
  });
  final FixedExtentScrollController controller;
  final int itemCount;
  final String label;
  final ValueChanged<int> onSelectedItemChanged;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: CupertinoPicker.builder(
        scrollController: controller,
        itemExtent: 36,
        magnification: 1.08,
        useMagnifier: true,
        onSelectedItemChanged: onSelectedItemChanged,
        childCount: itemCount,
        itemBuilder: (context, index) {
          return Center(
            child: Text(
              '$index $label',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          );
        },
      ),
    );
  }
}
