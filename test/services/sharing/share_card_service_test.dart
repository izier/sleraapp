import 'package:flutter_test/flutter_test.dart';
import 'package:slera/services/sharing/share_card_service.dart';

void main() {
  group('ShareCardService Unit Tests', () {
    test('buildShareUrl generates correct URL for recipe', () {
      final url = ShareCardService.buildShareUrl(id: 'recipe_123', type: 'recipe');
      expect(url, contains('rendersharecard'));
      expect(url, contains('id=recipe_123'));
      expect(url, contains('type=recipe'));
    });

    test('buildShareUrl generates correct URL for bite', () {
      final url = ShareCardService.buildShareUrl(id: 'bite_999', type: 'bite');
      expect(url, contains('rendersharecard'));
      expect(url, contains('id=bite_999'));
      expect(url, contains('type=bite'));
    });

    test('buildShareUrl returns empty string for blank ID', () {
      final url = ShareCardService.buildShareUrl(id: '   ');
      expect(url, isEmpty);
    });
  });
}
