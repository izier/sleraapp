import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../loading/loading_widgets.dart';

class SmartParserField extends StatefulWidget {
  const SmartParserField({
    super.key,
    required this.hintText,
    required this.onParsed,
    this.isProcessing = false,
    this.keyboardType,
    this.maxLines,
    this.textInputAction,
  });
  final String hintText;
  final Function(String) onParsed;
  final bool isProcessing;
  final TextInputType? keyboardType;
  final int? maxLines;
  final TextInputAction? textInputAction;

  @override
  State<SmartParserField> createState() => _SmartParserFieldState();
}

class _SmartParserFieldState extends State<SmartParserField>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  final TextEditingController _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            borderRadius: AppRadius.inputRadius,
            boxShadow: widget.isProcessing
                ? [
                    BoxShadow(
                      color: AppColors.aiMagic.withValues(
                        alpha: 0.2 * _pulseController.value,
                      ),
                      blurRadius: 15,
                      spreadRadius: 2,
                    ),
                  ]
                : [],
          ),
          child: TextField(
            controller: _controller,
            keyboardType: widget.keyboardType,
            maxLines: widget.maxLines,
            textInputAction: widget.textInputAction,
            style: AppTypography.subheadline,
            decoration: InputDecoration(
              hintText: widget.hintText,
              fillColor: widget.isProcessing
                  ? AppColors.aiMagic.withValues(alpha: 0.05)
                  : Theme.of(context).colorScheme.surface,
              filled: true,
              prefixIcon: Icon(
                CupertinoIcons.sparkles,
                color: widget.isProcessing
                    ? AppColors.aiMagic
                    : AppColors.textTertiary,
                size: 20,
              ),
              suffixIcon: widget.isProcessing
                  ? const Padding(
                      padding: EdgeInsets.all(AppSpacing.base),
                      child: SizedBox(
                        width: AppSpacing.groupedPadding,
                        height: AppSpacing.groupedPadding,
                        child: AppleLoadingIndicator(
                          size: AppSpacing.groupedPadding,
                          color: AppColors.aiMagic,
                          strokeWidth: 2,
                        ),
                      ),
                    )
                  : IconButton(
                      icon: const Icon(
                        CupertinoIcons.arrow_up,
                        color: AppColors.primary,
                      ),
                      onPressed: () {
                        if (_controller.text.isNotEmpty) {
                          widget.onParsed(_controller.text);
                          _controller.clear();
                        }
                      },
                    ),
              border: const OutlineInputBorder(
                borderRadius: AppRadius.inputRadius,
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppRadius.inputRadius,
                borderSide: widget.isProcessing
                    ? const BorderSide(color: AppColors.aiMagic, width: 1)
                    : BorderSide.none,
              ),
            ),
          ),
        );
      },
    );
  }
}
