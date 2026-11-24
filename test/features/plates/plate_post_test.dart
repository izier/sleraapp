import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/plates/domain/entities/plate_post.dart';
import 'package:slera/features/plates/presentation/providers/plate_providers.dart';
import 'package:slera/features/plates/presentation/widgets/plate_feed_card.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/social/presentation/providers/repost_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/layout/slera_grouped_section.dart';
import 'package:slera/shared/widgets/social/social_action_bar.dart';

class _NullAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    with Fake
    implements AuthNotifier {
  _NullAuthNotifier() : super(const AsyncValue.data(null));
}

void main() {
  group('PlatePost domain & validation', () {
    test(
      'toCreateMap supports recipe-attached Posts with rating and sanitizes URLs',
      () {
        final post = PlatePost(
          id: 'p1',
          userId: 'user_1',
          recipeId: 'rec_1',
          recipeTitle: 'Nasi Goreng Kampung',
          caption: 'So fragrant and quick!',
          tweakNote: 'Added extra bird eye chili',
          rating: 7.0,
          photoUrl: 'http://insecure.example.com/photo.jpg',
          photoUrls: const [
            'https://firebasestorage.googleapis.com/v0/b/slera/o/p1.jpg',
            'http://insecure.example.com/p2.jpg',
            'https://firebasestorage.googleapis.com/v0/b/slera/o/p3.jpg',
          ],
          visibility: 'public',
          likeCount: 99,
          commentsCount: 42,
          repostsCount: 15,
          createdAt: DateTime(2026, 11, 24),
          authorName: '',
          authorAvatarUrl: 'file:///local/avatar.png',
        );

        final payload = post.toCreateMap();
        expect(payload['userId'], 'user_1');
        expect(payload['recipeId'], 'rec_1');
        expect(payload['recipeTitle'], 'Nasi Goreng Kampung');
        expect(payload['rating'], 5.0);
        expect(payload['likeCount'], 0);
        expect(payload['commentsCount'], 0);
        expect(payload['repostsCount'], 0);
        expect(
          payload['photoUrl'],
          'https://firebasestorage.googleapis.com/v0/b/slera/o/p1.jpg',
        );
        expect(payload['photoUrls'], [
          'https://firebasestorage.googleapis.com/v0/b/slera/o/p1.jpg',
          'https://firebasestorage.googleapis.com/v0/b/slera/o/p3.jpg',
        ]);
        expect(payload['authorAvatarUrl'], isNull);
        expect(payload['authorName'], 'Chef');
        expect(payload['visibility'], 'public');
        expect(payload['createdAt'], isA<FieldValue>());
      },
    );

    test('supports standalone Posts without recipeId or rating', () {
      final post = PlatePost(
        id: 'p_q',
        userId: 'user_1',
        caption: 'Anyone have a crispy smash burger recipe?',
        visibility: 'public',
        createdAt: DateTime(2026, 11, 24),
        authorName: 'Chef Maya',
      );

      expect(post.hasAttachedRecipe, isFalse);
      expect(post.hasRating, isFalse);
      final payload = post.toCreateMap();
      expect(payload['recipeId'], isNull);
      expect(payload['recipeTitle'], isNull);
      expect(payload['rating'], isNull);
      expect(payload['caption'], 'Anyone have a crispy smash burger recipe?');
    });

    test('fromMap parses fields accurately including https images and counts', () {
      final post = PlatePost.fromMap('post_42', {
        'userId': 'u2',
        'recipeId': 'rec_2',
        'recipeTitle': 'Soto Ayam',
        'caption': 'Warm comfort bowl',
        'tweakNote': 'Extra lime',
        'rating': 4,
        'photoUrl': 'https://firebasestorage.googleapis.com/v0/b/slera/o/p.jpg',
        'visibility': 'private',
        'likeCount': 3,
        'commentsCount': 7,
        'repostsCount': 5,
        'authorName': 'Rani',
      });

      expect(post.id, 'post_42');
      expect(post.isPublic, isFalse);
      expect(post.hasAttachedRecipe, isTrue);
      expect(post.hasRating, isTrue);
      expect(post.rating, 4.0);
      expect(post.photoUrl, startsWith('https://'));
      expect(post.effectivePhotoUrls, [
        'https://firebasestorage.googleapis.com/v0/b/slera/o/p.jpg',
      ]);
      expect(post.commentsCount, 7);
      expect(post.repostsCount, 5);
      expect(post.tweakNote, 'Extra lime');
    });
  });

  group('PlateFeedCard Post social UI', () {
    testWidgets(
      'renders author, caption, tweak note, quoted recipe box, Like, Comment, Repost, and Save when public',
      (tester) async {
        final post = PlatePost(
          id: 'post_1',
          userId: 'user_1',
          recipeId: 'rec_1',
          recipeTitle: 'Nasi Goreng Kampung',
          caption: 'Cooked this in 12 minutes for dinner!',
          tweakNote: 'Used butter instead of oil',
          rating: 5,
          visibility: 'public',
          likeCount: 2,
          commentsCount: 4,
          repostsCount: 3,
          createdAt: DateTime(2026, 11, 24),
          authorName: 'Chef Maya',
        );

        final quotedRecipe = Recipe(
          id: 'rec_1',
          title: 'Nasi Goreng Kampung',
          description: 'Smoky rice',
          ingredients: const [],
          steps: const [],
          authorId: 'chef_orig',
          sourceAuthor: 'Chef Budi',
          createdAt: DateTime(2026, 11, 1),
          servings: 2,
          sourceType: 'manual',
          originalLanguage: 'id',
          ratingAverage: 4.8,
          ratingCount: 12,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith((ref) => _NullAuthNotifier()),
              plateLikedByMeProvider(
                post.id,
              ).overrideWith((ref) => Stream.value(false)),
              userSavedPostIdsProvider.overrideWith(
                (ref) => Stream.value(const <String>{}),
              ),
              isItemRepostedProvider(
                post.id,
              ).overrideWith((ref) => Stream.value(false)),
              quotedRecipeProvider(
                post.recipeId!,
              ).overrideWith((ref) async => quotedRecipe),
            ],
            child: MaterialApp(
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('en')],
              theme: appLightTheme.copyWith(
                extensions: [AppThemeExtension.light],
              ),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: PlateFeedCard(plate: post),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Chef Maya'), findsOneWidget);
        expect(find.text('Cooked this in 12 minutes for dinner!'), findsOneWidget);
        expect(find.text('Used butter instead of oil'), findsOneWidget);
        expect(find.text('Nasi Goreng Kampung'), findsOneWidget);
        expect(find.text('by Chef Budi'), findsOneWidget);
        expect(find.text('4.8'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('4'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('5'), findsOneWidget);
        // Bottom row shows SocialActionBar with Like, Comment, Repost, Save.
        expect(find.byType(SocialActionBar), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is AppIcon && w.svgAssetPath == SleraIcons.repost,
          ),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is AppIcon && w.svgAssetPath == SleraIcons.bookmark,
          ),
          findsOneWidget,
        );

        // Overflow menu uses horizontal dots and opens a Pantry-style bottom action sheet.
        final moreIcon = find.byWidgetPredicate(
          (w) => w is AppIcon && w.iconPair == AppIcons.more,
        );
        expect(moreIcon, findsOneWidget);
        await tester.tap(moreIcon);
        await tester.pumpAndSettle();
        expect(find.byType(SleraListTile), findsAtLeast(1));
      },
    );

    testWidgets(
      'hides Repost & Share on private post and omits quoted recipe/rating on standalone post',
      (tester) async {
        final privatePost = PlatePost(
          id: 'post_priv',
          userId: 'user_1',
          caption: 'My personal midnight burger notes.',
          visibility: 'private',
          createdAt: DateTime(2026, 11, 24),
          authorName: 'Chef Maya',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith((ref) => _NullAuthNotifier()),
              plateLikedByMeProvider(
                privatePost.id,
              ).overrideWith((ref) => Stream.value(false)),
              userSavedPostIdsProvider.overrideWith(
                (ref) => Stream.value(const <String>{}),
              ),
              isItemRepostedProvider(
                privatePost.id,
              ).overrideWith((ref) => Stream.value(false)),
            ],
            child: MaterialApp(
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('en')],
              theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: PlateFeedCard(plate: privatePost),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Only me'), findsOneWidget);
        expect(
          find.text('My personal midnight burger notes.'),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is AppIcon && w.svgAssetPath == SleraIcons.repost,
          ),
          findsNothing,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is AppIcon && w.svgAssetPath == SleraIcons.bookmark,
          ),
          findsOneWidget,
        );
      },
    );
  });
}
