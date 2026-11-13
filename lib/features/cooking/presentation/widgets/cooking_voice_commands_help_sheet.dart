import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../app/theme/tokens/app_radius.dart';
import '../../../../../app/theme/tokens/app_spacing.dart';
import '../../../../../app/theme/tokens/app_typography.dart';
import '../../../../../shared/widgets/modals/app_bottom_sheet.dart';

class CookingVoiceCommandsHelpSheet extends StatelessWidget {
  const CookingVoiceCommandsHelpSheet({super.key, required this.languageCode});

  final String languageCode;

  static void show(BuildContext context, String languageCode) {
    final isIndonesian = languageCode.trim().toLowerCase().startsWith('id');
    final title = isIndonesian ? 'Bantuan Suara Memasak' : 'Cooking Voice Help';
    AppBottomSheet.show(
      context: context,
      title: title,
      child: CookingVoiceCommandsHelpSheet(languageCode: languageCode),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIndonesian = languageCode.trim().toLowerCase().startsWith('id');

    final categories = isIndonesian
        ? _indonesianCategories()
        : _englishCategories();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isIndonesian
              ? 'Anda dapat mengontrol aktivitas memasak menggunakan perintah suara di bawah ini. Pastikan mikrofon aktif.'
              : 'You can control your cooking session hands-free using these voice commands. Make sure microphone is active.',
          style: AppTypography.subheadline.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ...categories.map((cat) => _buildCategoryCard(context, cat)),
      ],
    );
  }

  Widget _buildCategoryCard(BuildContext context, _CommandCategory cat) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(cat.icon, color: theme.colorScheme.primary, size: 20),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  cat.title,
                  style: AppTypography.headline.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ...cat.commands.map(
              (cmd) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '• ',
                      style: AppTypography.body.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: AppTypography.body.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                          children: [
                            TextSpan(
                              text: '"${cmd.example}"',
                              style: AppTypography.body.copyWith(
                                fontWeight: FontWeight.w600,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                            TextSpan(
                              text: ' — ${cmd.description}',
                              style: AppTypography.footnote.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<_CommandCategory> _englishCategories() {
    return [
      _CommandCategory(
        title: 'Step Navigation',
        icon: CupertinoIcons.arrow_right_arrow_left,
        commands: [
          _CommandExample('Next step', 'Go to the next step'),
          _CommandExample('Previous step', 'Go to the previous step'),
          _CommandExample('Go to step 3', 'Jump directly to step 3'),
          _CommandExample(
            'Read current step',
            'Hear the instruction read aloud',
          ),
        ],
      ),
      _CommandCategory(
        title: 'Ingredients View',
        icon: CupertinoIcons.list_bullet,
        commands: [
          _CommandExample('Show ingredients', 'Open the ingredients panel'),
          _CommandExample('Hide ingredients', 'Close the ingredients panel'),
          _CommandExample(
            'Read ingredients',
            'Hear all ingredients read aloud',
          ),
          _CommandExample(
            'Scroll ingredients down',
            'Scroll the ingredient list down',
          ),
        ],
      ),
      _CommandCategory(
        title: 'Kitchen Timers',
        icon: CupertinoIcons.timer,
        commands: [
          _CommandExample(
            'Start timer 5 minutes',
            'Start a new timer for 5 minutes',
          ),
          _CommandExample('Pause timer', 'Pause the active timer'),
          _CommandExample('Resume timer', 'Continue the paused timer'),
          _CommandExample('Time left', 'Hear the remaining time on the timer'),
        ],
      ),
    ];
  }

  List<_CommandCategory> _indonesianCategories() {
    return [
      _CommandCategory(
        title: 'Navigasi Langkah',
        icon: CupertinoIcons.arrow_right_arrow_left,
        commands: [
          _CommandExample(
            'Langkah berikutnya',
            'Pindah ke langkah selanjutnya',
          ),
          _CommandExample(
            'Langkah sebelumnya',
            'Kembali ke langkah sebelumnya',
          ),
          _CommandExample('Ke langkah 3', 'Langsung lompat ke langkah 3'),
          _CommandExample(
            'Bacakan langkah',
            'Dengarkan teks langkah dibacakan',
          ),
        ],
      ),
      _CommandCategory(
        title: 'Tampilan Bahan',
        icon: CupertinoIcons.list_bullet,
        commands: [
          _CommandExample('Lihat bahan', 'Buka panel daftar bahan'),
          _CommandExample('Tutup bahan', 'Tutup panel daftar bahan'),
          _CommandExample('Bacakan bahan', 'Dengarkan daftar bahan dibacakan'),
          _CommandExample('Scroll bahan bawah', 'Geser daftar bahan ke bawah'),
        ],
      ),
      _CommandCategory(
        title: 'Timer Dapur',
        icon: CupertinoIcons.timer,
        commands: [
          _CommandExample(
            'Mulai timer 5 menit',
            'Mulai penghitung waktu 5 menit',
          ),
          _CommandExample('Jeda timer', 'Hentikan sementara timer aktif'),
          _CommandExample('Lanjutkan timer', 'Lanjutkan timer yang dijeda'),
          _CommandExample('Sisa waktu', 'Dengarkan sisa waktu timer sekarang'),
        ],
      ),
    ];
  }
}

class _CommandCategory {
  _CommandCategory({
    required this.title,
    required this.icon,
    required this.commands,
  });
  final String title;
  final IconData icon;
  final List<_CommandExample> commands;
}

class _CommandExample {
  _CommandExample(this.example, this.description);
  final String example;
  final String description;
}
