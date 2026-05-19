import 'package:flutter/material.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../loading/loading_widgets.dart';

class SmartParserField extends StatefulWidget {
  const SmartParserField({
    super.key,
    required this.hintText,
    required this.onParsed,
    this.isProcessing = false,
  });
  final String hintText;
  final Function(String) onParsed;
  final bool isProcessing;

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
            borderRadius: BorderRadius.circular(20),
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
            maxLines: null,
            style: AppTypography.subheadline,
            decoration: InputDecoration(
              hintText: widget.hintText,
              fillColor: widget.isProcessing
                  ? AppColors.aiMagic.withValues(alpha: 0.05)
                  : Theme.of(context).colorScheme.surface,
              filled: true,
              prefixIcon: Icon(
                Icons.auto_awesome,
                color: widget.isProcessing
                    ? AppColors.aiMagic
                    : AppColors.textTertiary,
                size: 20,
              ),
              suffixIcon: widget.isProcessing
                  ? const Padding(
                      padding: EdgeInsets.all(12.0),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: AppleLoadingIndicator(
                          size: 20,
                          color: AppColors.aiMagic,
                          strokeWidth: 2,
                        ),
                      ),
                    )
                  : IconButton(
                      icon: const Icon(
                        Icons.arrow_upward_rounded,
                        color: AppColors.primary,
                      ),
                      onPressed: () {
                        if (_controller.text.isNotEmpty) {
                          widget.onParsed(_controller.text);
                          _controller.clear();
                        }
                      },
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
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
