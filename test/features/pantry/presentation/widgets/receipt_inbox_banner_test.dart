import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/pantry/domain/entities/receipt_intake_item.dart';
import 'package:slera/features/pantry/presentation/providers/receipt_inbox_provider.dart';
import 'package:slera/features/pantry/presentation/widgets/subwidgets/receipt_inbox_banner.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/buttons/slera_icon_button.dart';

class FakeReceiptInboxController implements ReceiptInboxController {
  bool dismissCalled = false;
  bool applyCalled = false;

  @override
  Future<void> dismissBatch({
    required String householdId,
    required String batchId,
  }) async {
    dismissCalled = true;
  }

  @override
  Future<void> applyBatchToShopping(ReceiptIntakeBatch batch) async {
    applyCalled = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockPersonalizationNotifier extends PersonalizationNotifier {
  @override
  Future<UserPersonalization> build() async => UserPersonalization.empty().copyWith(
        currency: 'IDR',
        region: 'Indonesia',
      );
}

void main() {
  group('ReceiptInboxBanner Widget Tests', () {
    final sampleBatch = ReceiptIntakeBatch(
      id: 'intake_test_1',
      householdId: 'h_test',
      senderId: '+628123456789',
      channel: 'whatsapp',
      status: 'pending_review',
      storeName: 'Super Indo',
      total: 145000.0,
      currency: 'IDR',
      itemCount: 4,
      items: const [
        ReceiptIntakeLine(
          name: 'Bayam',
          quantity: 2,
          unit: 'ikat',
          price: 9000,
          category: 'Produce',
        ),
      ],
      createdAt: DateTime.now(),
    );

    testWidgets('renders ReceiptInboxBanner with store name, item count, and triggers actions', (tester) async {
      final fakeController = FakeReceiptInboxController();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            receiptInboxProvider.overrideWithValue(AsyncValue.data([sampleBatch])),
            receiptInboxControllerProvider.overrideWithValue(fakeController),
            personalizationProvider.overrideWith(() => MockPersonalizationNotifier()),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('id'),
            theme: ThemeData.light().copyWith(
              extensions: const [AppThemeExtension.light],
            ),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: ReceiptInboxBanner(),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Channel badge & Store name
      expect(find.text('WhatsApp'), findsOneWidget);
      expect(find.text('Super Indo'), findsOneWidget);

      // Price & item count
      expect(find.textContaining('4'), findsOneWidget);
      expect(find.textContaining('145.000'), findsOneWidget);

      // Review Action Button
      expect(find.text('Review & Simpan'), findsOneWidget);

      // Tap review action
      await tester.tap(find.text('Review & Simpan'));
      await tester.pump();
      expect(fakeController.applyCalled, isTrue);

      // Tap dismiss icon
      await tester.tap(find.byType(SleraIconButton));
      await tester.pump();
      expect(fakeController.dismissCalled, isTrue);

      // Settle any pending toast timers
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });

    testWidgets('renders empty SizedBox when no pending batches', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            receiptInboxProvider.overrideWithValue(const AsyncValue.data([])),
            personalizationProvider.overrideWith(() => MockPersonalizationNotifier()),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: ReceiptInboxBanner(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Super Indo'), findsNothing);
    });
  });
}
