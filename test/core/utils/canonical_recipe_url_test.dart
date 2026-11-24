import 'package:flutter_test/flutter_test.dart';
import 'package:slera/core/utils/canonical_recipe_url.dart';

void main() {
  group('canonicalizeRecipeUrl', () {
    test('normalizes YouTube watch, shortlink, Shorts, Live, and mobile hosts identically', () {
      const variants = [
        'https://www.youtube.com/watch?v=dQw4w9WgXcQ&si=tracking123',
        'https://youtu.be/dQw4w9WgXcQ?si=sharetoken&t=12',
        'https://m.youtube.com/shorts/dQw4w9WgXcQ/?feature=share',
        'https://www.youtube.com/live/dQw4w9WgXcQ?utm_source=ig',
        'https://youtube.com/embed/dQw4w9WgXcQ#player',
      ];

      final first = canonicalizeRecipeUrl(variants.first);
      expect(first, isNotNull);
      expect(first!.canonicalUrl, 'https://www.youtube.com/watch?v=dQw4w9WgXcQ');
      expect(first.canonicalCacheKey, 'youtube:dQw4w9WgXcQ');
      expect(first.cacheHash, matches(RegExp(r'^[a-f0-9]{64}$')));

      for (final raw in variants.skip(1)) {
        final normalized = canonicalizeRecipeUrl(raw);
        expect(normalized, isNotNull);
        expect(normalized!.cacheHash, first.cacheHash);
        expect(normalized.canonicalUrl, first.canonicalUrl);
      }
    });

    test('strips tracking parameters and trailing slashes across social and blog URLs', () {
      final igA = canonicalizeRecipeUrl(
        'https://www.instagram.com/reels/C888XYZ/?igsh=MTc4MmM1YmI2Ng==&utm_source=ig_web_copy_link',
      );
      final igB = canonicalizeRecipeUrl(
        'https://instagram.com/reel/C888XYZ#caption',
      );
      expect(igA, isNotNull);
      expect(igB, isNotNull);
      expect(igA!.canonicalCacheKey, 'instagram:C888XYZ');
      expect(igA.cacheHash, igB!.cacheHash);
      expect(igA.canonicalUrl, 'https://www.instagram.com/reel/C888XYZ/');

      final ttA = canonicalizeRecipeUrl(
        'https://www.tiktok.com/@Chef_ID/video/7400001?_r=1&_t=8abc&is_from_webapp=1',
      );
      final ttB = canonicalizeRecipeUrl(
        'https://m.tiktok.com/v/7400001.html?utm_campaign=share',
      );
      expect(ttA, isNotNull);
      expect(ttB, isNotNull);
      expect(ttA!.canonicalCacheKey, 'tiktok:7400001');
      expect(ttA.cacheHash, ttB!.cacheHash);

      final xA = canonicalizeRecipeUrl(
        'https://twitter.com/chef_id/status/1900123?s=20&t=xyz',
      );
      final xB = canonicalizeRecipeUrl(
        'https://x.com/i/status/1900123/',
      );
      expect(xA, isNotNull);
      expect(xB, isNotNull);
      expect(xA!.canonicalCacheKey, 'x:1900123');
      expect(xA.cacheHash, xB!.cacheHash);

      final blogA = canonicalizeRecipeUrl(
        'https://AllRecipes.com/recipe/12345/crispy-chicken/?utm_source=pinterest&fbclid=abc#steps',
      );
      final blogB = canonicalizeRecipeUrl(
        'https://www.allrecipes.com/recipe/12345/crispy-chicken/',
      );
      expect(blogA, isNotNull);
      expect(blogB, isNotNull);
      expect(blogA!.cacheHash, blogB!.cacheHash);
    });

    test('returns null for non-HTTP inputs and plain recipe text', () {
      expect(canonicalizeRecipeUrl(''), isNull);
      expect(canonicalizeRecipeUrl('2 eggs, 1 tbsp butter'), isNull);
      expect(canonicalizeRecipeUrl('ftp://example.com/recipe'), isNull);
    });
  });
}
