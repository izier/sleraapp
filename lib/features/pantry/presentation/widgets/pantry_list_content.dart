import 'dart:async';

import 'package:bumbu/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/inputs/smart_parser_field.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/extensions/pantry_item_ui.dart';
import '../../domain/mappers/pantry_line_ui_mapper.dart';
import '../../domain/services/pantry_quick_parser.dart';
import '../../../../shared/widgets/list_items/probabilistic_pantry_tile.dart';
import '../providers/pantry_providers.dart';

/// Pantry list UI (smart add, sections, tiles). Use inside a [TabBarView], full
/// [Scaffold], or nested scroll view — set [topSpacerHeight] and [showInlineActions] accordingly.
class PantryListContent extends ConsumerWidget {
  const PantryListContent({
    super.key,
    this.topSpacerHeight = 0,
    this.showInlineActions = false,
  });

  /// Extra space above the form (e.g. for a transparent app bar overlay).
  final double topSpacerHeight;

  /// When true, shows scan + add icons above the smart field (for embedded tabs).
  final bool showInlineActions;

  static void showAddSheet(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.md,
            right: AppSpacing.md,
            top: AppSpacing.sm,
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom
              + FloatingNavBar.totalHeight(context),
          ),
          child: _PantryAddSheetBody(
            title: t.pantryAddSheetTitle,
            hintText: t.pantrySmartAddHint,
            onSubmit: (text) async {
              await Future<void>.delayed(const Duration(milliseconds: 320));
              final saved = await _persistParsed(ref, text);
              if (!sheetContext.mounted) return;
              if (!saved) {
                final user = ref.read(authStateProvider).asData?.value;
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      user == null
                          ? t.notAuthenticated
                          : t.errorSomethingWentWrong,
                    ),
                  ),
                );
                return;
              }
              Navigator.of(sheetContext).pop();
              messenger.showSnackBar(SnackBar(content: Text(t.pantryItemAdded)));
            },
          ),
        );
      },
    );
  }

  /// Returns `true` if a Firestore write was attempted (and completed without throwing).
  static Future<bool> _persistParsed(WidgetRef ref, String text) async {
    final draft = PantryQuickParser.parse(text);
    if (draft == null) return false;

    final user = ref.read(authStateProvider).asData?.value;
    if (user == null) return false;

    try {
      await ref.read(pantryRepositoryProvider).appendSmartParseAdd(
            userId: user.id,
            actorUserId: user.id,
            draft: draft,
          );
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final linesAsync = ref.watch(pantryLinesProvider);

    return linesAsync.when(
      data: (lines) {
        final items = lines.map((e) => e.toPantryItem()).toList();
        final inStock = items.where((e) => !e.isProbabilisticUi).toList();
        final uncertain = items.where((e) => e.isProbabilisticUi).toList();

        return ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            SizedBox(height: topSpacerHeight),
            if (showInlineActions)
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.qr_code_scanner),
                      tooltip: t.pantryScanComingSoon,
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(t.pantryScanComingSoon)),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      tooltip: t.pantryAddSheetTitle,
                      onPressed: () => showAddSheet(context, ref),
                    ),
                  ],
                ),
              ),
            if (showInlineActions) const SizedBox(height: AppSpacing.sm),
            SmartParserField(
              hintText: t.pantrySmartAddHint,
              onParsed: (text) async {
                await Future<void>.delayed(const Duration(milliseconds: 320));
                if (!context.mounted) return;
                final messenger = ScaffoldMessenger.of(context);
                final saved = await _persistParsed(ref, text);
                if (!context.mounted) return;
                if (!saved) {
                  final user = ref.read(authStateProvider).asData?.value;
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        user == null
                            ? t.notAuthenticated
                            : t.errorSomethingWentWrong,
                      ),
                    ),
                  );
                  return;
                }
                messenger.showSnackBar(
                  SnackBar(content: Text(t.pantryItemAdded)),
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Text(t.pantryInStock, style: AppTypography.h3),
            const SizedBox(height: AppSpacing.sm),
            if (inStock.isEmpty)
              Text(t.pantryEmptyInStock, style: AppTypography.bodySmall)
            else
              ...inStock.map(
                (item) => ProbabilisticPantryTile(
                  name: item.name,
                  amount: item.displayAmountLabel,
                  confidence: item.confidence01,
                  onTap: () => _showEditMenu(context, ref, item, t),
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Text(t.pantryMightBeOut, style: AppTypography.h3),
                const SizedBox(width: 8),
                Icon(Icons.auto_awesome, size: 18, color: Colors.deepPurpleAccent.shade200),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (uncertain.isEmpty)
              Text(t.pantryEmptyUncertain, style: AppTypography.bodySmall)
            else
              ...uncertain.map(
                (item) => ProbabilisticPantryTile(
                  name: item.name,
                  amount: item.displayAmountLabel,
                  confidence: item.confidence01,
                  onTap: () => _showEditMenu(context, ref, item, t),
                  onConfirm: () =>
                      PantryListContent._confirm(ref, context, item.id, t),
                ),
              ),
            const SizedBox(height: 100),
          ],
        );
      },
      loading: () => ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          SizedBox(height: topSpacerHeight + 40),
          const Center(child: CircularProgressIndicator()),
        ],
      ),
      error: (e, _) => ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          SizedBox(height: topSpacerHeight),
          Text(t.errorSomethingWentWrong, style: AppTypography.bodyMedium),
          const SizedBox(height: AppSpacing.sm),
          SelectableText('$e', style: AppTypography.bodySmall),
        ],
      ),
    );
  }

  static Future<void> _confirm(
    WidgetRef ref,
    BuildContext context,
    String lineId,
    AppLocalizations t,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final user = ref.read(authStateProvider).asData?.value;
    if (user == null) {
      messenger.showSnackBar(SnackBar(content: Text(t.notAuthenticated)));
      return;
    }
    try {
      await ref.read(pantryRepositoryProvider).confirmLineInStock(
            userId: user.id,
            actorUserId: user.id,
            lineId: lineId,
          );
    } catch (_) {
      if (context.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(t.errorSomethingWentWrong)));
      }
    }
  }

  static void _showEditMenu(
    BuildContext context,
    WidgetRef ref,
    dynamic item, // PantryItem
    AppLocalizations t,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom
                + FloatingNavBar.totalHeight(context),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.delete_outline, color: AppColors.error),
                title: Text(t.delete, style: const TextStyle(color: AppColors.error)),
                onTap: () async {
                  final user = ref.read(authStateProvider).asData?.value;
                  if (user != null) {
                    await ref.read(pantryRepositoryProvider).deleteLine(
                          userId: user.id,
                          lineId: item.id,
                        );
                  }
                  if (context.mounted) Navigator.pop(context);
                },
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}

class _PantryAddSheetBody extends StatefulWidget {
  const _PantryAddSheetBody({
    required this.title,
    required this.hintText,
    required this.onSubmit,
  });

  final String title;
  final String hintText;
  final Future<void> Function(String text) onSubmit;

  @override
  State<_PantryAddSheetBody> createState() => _PantryAddSheetBodyState();
}

class _PantryAddSheetBodyState extends State<_PantryAddSheetBody> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.title, style: AppTypography.h3),
        const SizedBox(height: AppSpacing.sm),
        SmartParserField(
          hintText: widget.hintText,
          isProcessing: _busy,
          onParsed: (text) {
            unawaited(_runSubmit(text));
          },
        ),
      ],
    );
  }

  Future<void> _runSubmit(String text) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onSubmit(text);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
