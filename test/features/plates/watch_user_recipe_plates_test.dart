import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/plates/data/repositories/plate_repository.dart';
import 'package:slera/features/plates/domain/entities/plate_post.dart';
import 'package:slera/features/plates/presentation/providers/plate_providers.dart';

class _TestAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    with Fake
    implements AuthNotifier {
  _TestAuthNotifier(AppUser? user) : super(AsyncData(user));
}

class _FakePlateRepository with Fake implements PlateRepository {
  _FakePlateRepository(this.plates);
  final List<PlatePost> plates;
  String? capturedRecipeId;
  String? capturedUserId;

  @override
  Stream<List<PlatePost>> watchUserRecipePlates(
    String recipeId,
    String userId,
  ) {
    capturedRecipeId = PlateRepository.normalizeParentRecipeId(recipeId);
    capturedUserId = userId.trim();
    return Stream.value(PlateRepository.sortPlatesNewestFirst(plates));
  }
}

void main() {
  group('PlateRepository.watchUserRecipePlates & userRecipePlatesProvider', () {
    test('normalizes _var_ variation ids to parent recipe id', () {
      expect(
        PlateRepository.normalizeParentRecipeId('rec_1_var_spicy'),
        'rec_1',
      );
      expect(PlateRepository.normalizeParentRecipeId('  rec_2  '), 'rec_2');
    });

    test('sortPlatesNewestFirst orders descending by createdAt client-side', () {
      final unsorted = [
        PlatePost(
          id: 'plate_old',
          userId: 'user_1',
          authorName: 'Chef',
          recipeId: 'rec_1',
          caption: 'First try',
          tweakNote: 'A bit salty',
          rating: 3.5,
          createdAt: DateTime.utc(2026, 11, 1),
        ),
        PlatePost(
          id: 'plate_newest',
          userId: 'user_1',
          authorName: 'Chef',
          recipeId: 'rec_1',
          caption: 'Nailed it',
          tweakNote: 'Use half the salt',
          rating: 5.0,
          createdAt: DateTime.utc(2026, 11, 20),
        ),
        PlatePost(
          id: 'plate_mid',
          userId: 'user_1',
          authorName: 'Chef',
          recipeId: 'rec_1',
          caption: 'Second try',
          tweakNote: 'Reduced salt by 25%',
          rating: 4.5,
          createdAt: DateTime.utc(2026, 11, 10),
        ),
      ];

      final sorted = PlateRepository.sortPlatesNewestFirst(unsorted);
      expect(
        sorted.map((p) => p.id).toList(),
        ['plate_newest', 'plate_mid', 'plate_old'],
      );
      // Original list stays unmutated.
      expect(unsorted.first.id, 'plate_old');
    });

    test('userRecipePlatesProvider returns empty when signed out and sorted plates when signed in', () async {
      final signedOutContainer = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => _TestAuthNotifier(null)),
          plateRepositoryProvider.overrideWithValue(
            _FakePlateRepository(const []),
          ),
        ],
      );
      addTearDown(signedOutContainer.dispose);
      final subOut = signedOutContainer.listen(
        userRecipePlatesProvider('rec_1'),
        (_, _) {},
      );
      addTearDown(subOut.close);
      expect(
        await signedOutContainer.read(userRecipePlatesProvider('rec_1').future),
        isEmpty,
      );

      final fakeRepo = _FakePlateRepository([
        PlatePost(
          id: 'p_1',
          userId: 'u_cook',
          authorName: 'Cook',
          recipeId: 'rec_1',
          caption: 'First',
          tweakNote: 'More pepper',
          createdAt: DateTime.utc(2026, 11, 2),
        ),
        PlatePost(
          id: 'p_2',
          userId: 'u_cook',
          authorName: 'Cook',
          recipeId: 'rec_1',
          caption: 'Latest',
          tweakNote: 'Less oil',
          createdAt: DateTime.utc(2026, 11, 15),
        ),
      ]);
      final signedInContainer = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => _TestAuthNotifier(
              const AppUser(id: 'u_cook', email: 'cook@slera.app'),
            ),
          ),
          plateRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(signedInContainer.dispose);
      final subIn = signedInContainer.listen(
        userRecipePlatesProvider('rec_1_var_2'),
        (_, _) {},
      );
      addTearDown(subIn.close);

      final plates = await signedInContainer.read(
        userRecipePlatesProvider('rec_1_var_2').future,
      );
      expect(fakeRepo.capturedRecipeId, 'rec_1');
      expect(fakeRepo.capturedUserId, 'u_cook');
      expect(plates.map((p) => p.id).toList(), ['p_2', 'p_1']);
    });
  });
}
