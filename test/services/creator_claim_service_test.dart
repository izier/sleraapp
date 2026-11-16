import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/services/social/creator_claim_service.dart';

class FakeDio extends Fake implements Dio {}
class FakeFirebaseAuth extends Fake implements FirebaseAuth {}
class FakeFirebaseAppCheck extends Fake implements FirebaseAppCheck {}

void main() {
  group('CreatorClaimService Unit Tests', () {
    late CreatorClaimService service;

    setUp(() {
      service = CreatorClaimService(
        dio: FakeDio(),
        auth: FakeFirebaseAuth(),
        appCheck: FakeFirebaseAppCheck(),
      );
    });

    test('canUserClaimRecipe returns true for matching social handle on unverified imported recipe', () {
      final recipe = Recipe(
        id: 'r1',
        title: 'Gordon Ramsay Scrambled Eggs',
        description: 'Classic scrambled eggs',
        ingredients: const [],
        steps: const [],
        authorId: 'external_source',
        createdAt: DateTime.now(),
        servings: 2,
        sourceType: 'imported',
        sourceUrl: 'https://instagram.com/p/123',
        sourceAuthor: '@gordonramsay',
        authorName: '@gordonramsay',
        isVerifiedCreator: false,
        originalLanguage: 'en',
      );

      const user = AppUser(

        id: 'u1',
        email: 'gordon@example.com',
        displayName: 'Gordon Ramsay',
        username: 'gordonramsay',
      );

      final canClaim = service.canUserClaimRecipe(recipe, user);
      expect(canClaim, isTrue);
    });

    test('canUserClaimRecipe returns false for user-authored recipe or substring handle match', () {
      final userOwnedRecipe = Recipe(
        id: 'r2',
        title: 'Homemade Eggs',
        description: 'User authored recipe',
        ingredients: const [],
        steps: const [],
        authorId: 'other_user_1',
        createdAt: DateTime.now(),
        servings: 2,
        sourceType: 'imported',
        sourceUrl: 'https://instagram.com/p/123',
        sourceAuthor: '@gordonramsay',
        authorName: '@gordonramsay',
        isVerifiedCreator: false,
        originalLanguage: 'en',
      );

      final importedRecipe = userOwnedRecipe.copyWith(authorId: 'external_source');

      const matchingUser = AppUser(
        id: 'u1',
        email: 'gordon@example.com',
        displayName: 'Gordon Ramsay',
        username: 'gordonramsay',
      );
      const substringUser = AppUser(
        id: 'u2',
        email: 'gordon@other.com',
        displayName: 'Chef',
        username: 'gordon',
      );

      expect(service.canUserClaimRecipe(userOwnedRecipe, matchingUser), isFalse);
      expect(service.canUserClaimRecipe(importedRecipe, substringUser), isFalse);
    });

    test('canUserClaimRecipe returns false if recipe is already verified', () {
      final recipe = Recipe(
        id: 'r1',
        title: 'Gordon Ramsay Scrambled Eggs',
        description: 'Classic scrambled eggs',
        ingredients: const [],
        steps: const [],
        authorId: 'u1',
        createdAt: DateTime.now(),
        servings: 2,
        sourceType: 'imported',
        sourceUrl: 'https://instagram.com/p/123',
        sourceAuthor: '@gordonramsay',
        authorName: 'Gordon Ramsay',
        isVerifiedCreator: true,
        originalLanguage: 'en',
      );

      const user = AppUser(

        id: 'u1',
        email: 'gordon@example.com',
        displayName: 'Gordon Ramsay',
        username: 'gordonramsay',
      );

      final canClaim = service.canUserClaimRecipe(recipe, user);
      expect(canClaim, isFalse);
    });
  });
}
