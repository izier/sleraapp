import 'package:bumbu/features/chat/presentation/pages/chat_page.dart';
import 'package:bumbu/features/chat/presentation/pages/chat_room_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('chatUsesBoundedListForWidth', () {
    test('keeps compact phones unbounded and bounds medium widths up', () {
      expect(chatUsesBoundedListForWidth(390), isFalse);
      expect(chatUsesBoundedListForWidth(600), isTrue);
      expect(chatUsesBoundedListForWidth(1200), isTrue);
    });
  });

  group('chatBubbleMaxWidthForWidth', () {
    test('caps bubbles on wider screens while scaling compact widths', () {
      expect(chatBubbleMaxWidthForWidth(390), closeTo(304.2, 0.01));
      expect(chatBubbleMaxWidthForWidth(840), 560);
      expect(chatBubbleMaxWidthForWidth(1200), 680);
    });
  });
}
