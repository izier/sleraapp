import 'dart:async';

import 'package:bumbu/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_state_panel.dart';
import '../../../../shared/widgets/inputs/kitchen_quick_add_card.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/extensions/pantry_item_ui.dart';
import '../../domain/mappers/pantry_line_ui_mapper.dart';
import '../../domain/services/pantry_quick_parser.dart';
import '../../../../shared/widgets/list_items/probabilistic_pantry_tile.dart';
import '../providers/pantry_providers.dart';

/// Pantry list UI (smart add, sections, tiles). Use inside a [TabBarView], full
/// [Scaffold], or nested scroll view — set [topSpacerHeight] and [showInlineActions] accordingly.
class PantryListContent extends ConsumerStatefulWidget {
  const PantryListContent({
    super.key,
    this.topSpacerHeight = 0,
    this.showInlineActions = false,
  });

  /// Extra space above the form (e.g. for a transparent app bar overlay).
  final double topSpacerHeight;

  /// When true, shows scan + add icons above the smart field (for embedded tabs).
  final bool showInlineActions;

  @override
  ConsumerState<PantryListContent> createState() => _PantryListContentState();

  static void showAddSheet(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.46,
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              MediaQuery.viewInsetsOf(sheetContext).bottom +
                  AppSpacing.lg +
                  MediaQuery.paddingOf(sheetContext).bottom,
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
                messenger.showSnackBar(
                  SnackBar(content: Text(t.pantryItemAdded)),
                );
              },
            ),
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
      await ref
          .read(pantryRepositoryProvider)
          .appendSmartParseAdd(
            userId: user.id,
            actorUserId: user.id,
            draft: draft,
          );
      return true;
    } catch (_) {
      return false;
    }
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
      await ref
          .read(pantryRepositoryProvider)
          .confirmLineInStock(
            userId: user.id,
            actorUserId: user.id,
            lineId: lineId,
          );
    } catch (_) {
      if (context.mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(t.errorSomethingWentWrong)),
        );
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
      useRootNavigator: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom:
                MediaQuery.viewInsetsOf(context).bottom +
                AppSpacing.lg +
                MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: AppColors.error,
                ),
                title: Text(
                  t.delete,
                  style: const TextStyle(color: AppColors.error),
                ),
                onTap: () async {
                  final user = ref.read(authStateProvider).asData?.value;
                  if (user != null) {
                    await ref
                        .read(pantryRepositoryProvider)
                        .deleteLine(userId: user.id, lineId: item.id);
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

class _PantryListContentState extends ConsumerState<PantryListContent> {
  final _pantryController = TextEditingController();
  var _isParsingInline = false;

  @override
  void dispose() {
    _pantryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
            SizedBox(height: widget.topSpacerHeight),
            if (widget.showInlineActions)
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
                      onPressed: () =>
                          PantryListContent.showAddSheet(context, ref),
                    ),
                  ],
                ),
              ),
            if (widget.showInlineActions) const SizedBox(height: AppSpacing.sm),
            KitchenQuickAddCard(
              title: t.pantryQuickAddTitle,
              primaryController: _pantryController,
              primaryHint: t.pantrySmartAddHint,
              buttonLabel: t.pantryAddItem,
              buttonIcon: Icons.inventory_2_outlined,
              isAdding: _isParsingInline,
              onAdd: () => unawaited(_addInline(_pantryController.text, t)),
            ),
            const SizedBox(height: AppSpacing.md),
            _PantrySummaryCard(
              label: t.pantrySummary(
                items.length,
                inStock.length,
                uncertain.length,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _PantrySection(
              title: t.pantryInStock,
              emptyMessage: t.pantryEmptyInStock,
              childCount: inStock.length,
              itemBuilder: (_, itemIndex) {
                final item = inStock[itemIndex];
                return ProbabilisticPantryTile(
                  name: item.name,
                  amount: item.displayAmountLabel,
                  confidence: item.confidence01,
                  onTap: () =>
                      PantryListContent._showEditMenu(context, ref, item, t),
                );
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _PantrySection(
              title: t.pantryMightBeOut,
              emptyMessage: t.pantryEmptyUncertain,
              childCount: uncertain.length,
              trailing: Icon(
                Icons.auto_awesome,
                size: AppSpacing.md,
                color: Theme.of(context).colorScheme.primary,
              ),
              itemBuilder: (_, itemIndex) {
                final item = uncertain[itemIndex];
                return ProbabilisticPantryTile(
                  name: item.name,
                  amount: item.displayAmountLabel,
                  confidence: item.confidence01,
                  onTap: () =>
                      PantryListContent._showEditMenu(context, ref, item, t),
                  onConfirm: () =>
                      PantryListContent._confirm(ref, context, item.id, t),
                );
              },
            ),
            if (items.isEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              AppStatePanel(
                icon: Icons.inventory_2_outlined,
                title: t.pantry,
                message: t.pantrySmartAddHint,
                compact: false,
              ),
            ],
            const SizedBox(height: AppSpacing.huge),
          ],
        );
      },
      loading: () => ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          SizedBox(height: widget.topSpacerHeight + AppSpacing.xl),
          const Center(child: AppleLoadingIndicator()),
        ],
      ),
      error: (e, _) => ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          SizedBox(height: widget.topSpacerHeight),
          AppStatePanel.error(
            title: t.errorSomethingWentWrong,
            message: e.toString(),
            compact: false,
          ),
        ],
      ),
    );
  }

  Future<void> _addInline(String text, AppLocalizations t) async {
    if (_isParsingInline) return;
    setState(() => _isParsingInline = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 320));
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final saved = await PantryListContent._persistParsed(ref, text);
      if (!mounted) return;
      if (!saved) {
        final user = ref.read(authStateProvider).asData?.value;
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              user == null ? t.notAuthenticated : t.errorSomethingWentWrong,
            ),
          ),
        );
        return;
      }
      messenger.showSnackBar(SnackBar(content: Text(t.pantryItemAdded)));
      _pantryController.clear();
    } finally {
      if (mounted) setState(() => _isParsingInline = false);
    }
  }
}

class _PantrySummaryCard extends StatelessWidget {
  const _PantrySummaryCard({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: AppRadius.cardRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Row(
          children: [
            Icon(
              Icons.inventory_2_outlined,
              color: theme.colorScheme.onPrimaryContainer,
            ),
            const SizedBox(width: AppSpacing.base),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PantrySection extends StatelessWidget {
  const _PantrySection({
    required this.title,
    required this.emptyMessage,
    required this.childCount,
    required this.itemBuilder,
    this.trailing,
  });

  final String title;
  final String emptyMessage;
  final int childCount;
  final IndexedWidgetBuilder itemBuilder;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme = theme.extension<AppThemeExtension>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
            trailing ?? const SizedBox.shrink(),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (childCount == 0)
          DecoratedBox(
            decoration: BoxDecoration(
              color: appTheme.cardColor,
              borderRadius: AppRadius.cardRadius,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              child: Text(
                emptyMessage,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          for (var i = 0; i < childCount; i++) itemBuilder(context, i),
      ],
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
  final _controller = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KitchenQuickAddCard(
      title: widget.title,
      primaryController: _controller,
      primaryHint: widget.hintText,
      buttonLabel: AppLocalizations.of(context)!.pantryAddItem,
      buttonIcon: Icons.inventory_2_outlined,
      isAdding: _busy,
      onAdd: () => unawaited(_runSubmit(_controller.text)),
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
