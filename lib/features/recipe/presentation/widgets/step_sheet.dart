import 'package:slera/app/theme/app_theme.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:image_picker/image_picker.dart';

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
  Duration _currentPickerDuration = Duration.zero;
  List<int> _timers = [];
  List<String> _imageUrls = [];
  List<String> _videoUrls = [];
  int? _videoTimestamp;
  int? _videoEndTimestamp;
  var _isAddingTimer = false;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final step = widget.step;
    if (step != null) {
      _instruction.text = step.instruction;
      _timers = List.from(step.timers);
      _imageUrls = List.from(step.imageUrls);
      _videoUrls = List.from(step.videoUrls);
      _videoTimestamp = step.videoTimestamp;
      _videoEndTimestamp = step.videoEndTimestamp;
    }
    _initPickerControllers();
  }

  void _initPickerControllers() {
    _hourController = FixedExtentScrollController(initialItem: 0);
    _minuteController = FixedExtentScrollController(initialItem: 0);
    _secondController = FixedExtentScrollController(initialItem: 0);
  }

  @override
  void dispose() {
    _instruction.dispose();
    _hourController.dispose();
    _minuteController.dispose();
    _secondController.dispose();
    super.dispose();
  }

  void _setPickerDuration({int? hours, int? minutes, int? seconds}) {
    final currentHours = hours ?? _currentPickerDuration.inHours;
    final currentMinutes = minutes ?? _currentPickerDuration.inMinutes % 60;
    final currentSeconds = seconds ?? _currentPickerDuration.inSeconds % 60;
    var next = Duration(
      hours: currentHours,
      minutes: currentMinutes,
      seconds: currentSeconds,
    );

    if (next > _maxDuration) next = _maxDuration;

    setState(() => _currentPickerDuration = next);
  }

  void _addTimer() {
    if (_currentPickerDuration.inSeconds > 0) {
      setState(() {
        _timers = [..._timers, _currentPickerDuration.inSeconds];
        _currentPickerDuration = Duration.zero;
        _isAddingTimer = false;
        _hourController.jumpToItem(0);
        _minuteController.jumpToItem(0);
        _secondController.jumpToItem(0);
      });
    }
  }

  Future<void> _pickImage() async {
    final source = await AppBottomSheet.showImageSourcePicker(context);
    if (source != null) {
      final image = await _picker.pickImage(source: source);
      if (image != null) {
        setState(() => _imageUrls = [..._imageUrls, image.path]);
      }
    }
  }

  void _showVideoLinkDialog() {
    final t = widget.t;
    final controller = TextEditingController();
    AdaptiveDialog.show(
      context,
      title: t.addVideoLink,
      contentWidget: TextField(
        controller: controller,
        autofocus: true,
        style: AppTypography.subheadline,
        decoration: InputDecoration(
          hintText: t.videoUrlHint,
          hintStyle: AppTypography.subheadline.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        onSubmitted: (val) {
          if (val.trim().isNotEmpty) {
            setState(() => _videoUrls = [..._videoUrls, val.trim()]);
          }
          Navigator.pop(context);
        },
      ),
      actions: [
        AdaptiveDialogAction(
          onPressed: () => Navigator.pop(context),
          child: Text(t.cancel),
        ),
        AdaptiveDialogAction(
          isDefault: true,
          onPressed: () {
            if (controller.text.trim().isNotEmpty) {
              setState(
                () => _videoUrls = [..._videoUrls, controller.text.trim()],
              );
            }
            Navigator.pop(context);
          },
          child: Text(t.save),
        ),
      ],
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    Navigator.of(context).pop(
      Step(
        index: widget.index,
        instruction: _instruction.text.trim(),
        timers: List.unmodifiable(_timers),
        imageUrls: List.unmodifiable(_imageUrls),
        videoUrls: List.unmodifiable(_videoUrls),
        videoTimestamp: _videoTimestamp,
        videoEndTimestamp: _videoEndTimestamp,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_imageUrls.isNotEmpty) ...[
            SizedBox(
              height: 100,
              child: ListView.builder(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: _imageUrls.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: Stack(
                      children: [
                        RecipeImage(
                          url: _imageUrls[index],
                          width: 100,
                          height: 100,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        Positioned(
                          top: AppSpacing.xs,
                          right: AppSpacing.xs,
                          child: GestureDetector(
                            onTap: () => setState(
                              () =>
                                  _imageUrls = [..._imageUrls]..removeAt(index),
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(AppSpacing.xs),
                              decoration: const BoxDecoration(
                                color: AppColors.overlayMid,
                                shape: BoxShape.circle,
                              ),
                              child: const AppIcon(
                                AppIcons.close,
                                size: AppIconSize.inline - 4,
                                color: AppColors.textOnPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (_videoUrls.isNotEmpty) ...[
            SizedBox(
              height: 100,
              child: ListView.builder(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: _videoUrls.length,
                itemBuilder: (context, index) {
                  final videoUrl = _videoUrls[index];
                  final isNetwork =
                      videoUrl.startsWith('http://') ||
                      videoUrl.startsWith('https://');
                  final displayName = isNetwork
                      ? videoUrl
                      : videoUrl.split('/').last;

                  return Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: Stack(
                      children: [
                        Container(
                          width: 140,
                          height: 100,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              const AppIcon(
                                AppIcons.play,
                                selected: true,
                                size: AppIconSize.feature + 8,
                                color: AppColors.overlayMid,
                              ),
                              Positioned(
                                bottom: AppSpacing.xs,
                                left: AppSpacing.xs,
                                right: AppSpacing.xs,
                                child: Text(
                                  displayName,
                                  style: AppTypography.caption2.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          top: AppSpacing.xs,
                          right: AppSpacing.xs,
                          child: GestureDetector(
                            onTap: () => setState(
                              () =>
                                  _videoUrls = [..._videoUrls]..removeAt(index),
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(AppSpacing.xs),
                              decoration: const BoxDecoration(
                                color: AppColors.overlayMid,
                                shape: BoxShape.circle,
                              ),
                              child: const AppIcon(
                                AppIcons.close,
                                size: AppIconSize.inline - 4,
                                color: AppColors.textOnPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          TextFormField(
            controller: _instruction,
            autofocus: true,
            maxLines: 3,
            style: AppTypography.subheadline,
            decoration: InputDecoration(
              labelText: t.instruction,
              labelStyle: AppTypography.subheadlineEmphasized,
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? t.errorEmptyInstruction
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(t.addTimer, style: AppTypography.labelLarge),
              ),
              SleraButton.ghost(
                size: SleraButtonSize.small,
                onPressed: () =>
                    setState(() => _isAddingTimer = !_isAddingTimer),
                icon: AppIcon(
                  _isAddingTimer ? AppIcons.close : AppIcons.timer,
                  size: AppIconSize.inline,
                ),
                label: _isAddingTimer ? t.cancel : t.addTimer,
              ),
              SleraIconButton.tonal(
                onPressed: _pickImage,
                appIcon: AppIcons.camera,
                tooltip: t.addImage,
              ),
              const SizedBox(width: AppSpacing.xs),
              SleraIconButton.tonal(
                onPressed: _showVideoLinkDialog,
                appIcon: AppIcons.videocam,
                tooltip: t.addVideoLink,
              ),
            ],
          ),
          if (_timers.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: _timers.asMap().entries.map((entry) {
                final index = entry.key;
                final seconds = entry.value;
                final duration = Duration(seconds: seconds);
                final label = [
                  if (duration.inHours > 0) '${duration.inHours}h',
                  if (duration.inMinutes % 60 > 0)
                    '${duration.inMinutes % 60}m',
                  if (duration.inSeconds % 60 > 0)
                    '${duration.inSeconds % 60}s',
                ].join(' ');

                return Chip(
                  label: Text(label, style: AppTypography.footnote),
                  deleteIcon: const AppIcon(
                    AppIcons.close,
                    size: AppIconSize.inline - 2,
                  ),
                  onDeleted: () =>
                      setState(() => _timers = [..._timers]..removeAt(index)),
                  visualDensity: VisualDensity.compact,
                );
              }).toList(),
            ),
          ],
          if (_isAddingTimer) ...[
            const SizedBox(height: AppSpacing.md),
            DecoratedBox(
              decoration: BoxDecoration(
                color: theme.inputDecorationTheme.fillColor,
                borderRadius: AppRadius.cardRadius,
              ),
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Column(
                  children: [
                    SizedBox(
                      height: AppSpacing.huge,
                      child: Row(
                        children: [
                          _TimerColumn(
                            controller: _hourController,
                            itemCount: 24,
                            label: 'h',
                            onSelectedItemChanged: (value) =>
                                _setPickerDuration(hours: value),
                          ),
                          _TimerColumn(
                            controller: _minuteController,
                            itemCount: 60,
                            label: 'm',
                            onSelectedItemChanged: (value) =>
                                _setPickerDuration(minutes: value),
                          ),
                          _TimerColumn(
                            controller: _secondController,
                            itemCount: 60,
                            label: 's',
                            onSelectedItemChanged: (value) =>
                                _setPickerDuration(seconds: value),
                          ),
                        ],
                      ),
                    ),
                    SleraButton.ghost(
                      size: SleraButtonSize.small,
                      onPressed: _addTimer,
                      icon: const AppIcon(
                        AppIcons.check,
                        size: AppIconSize.inline,
                      ),
                      label: t.addTimer,
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: SleraButton.outlined(
                  onPressed: () => Navigator.of(context).pop(),
                  label: t.cancel,
                  width: double.infinity,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: SleraButton.filled(
                  onPressed: _submit,
                  label: widget.step == null ? t.addStep : t.saveStep,
                  width: double.infinity,
                ),
              ),
            ],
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
              style: AppTypography.subheadlineEmphasized,
            ),
          );
        },
      ),
    );
  }
}
