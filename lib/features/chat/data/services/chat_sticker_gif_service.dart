import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/chat_gif.dart';
import '../../domain/entities/chat_sticker.dart';
import '../../domain/services/chat_emoji_dataset.dart';

/// Sticker pack metadata for open-source and remote sticker collections.
class ChatStickerPackInfo {
  const ChatStickerPackInfo({
    required this.id,
    required this.title,
    required this.iconEmoji,
  });

  final String id;
  final String title;
  final String iconEmoji;
}

/// Mainstream & Open-Source Sticker and GIF source API service.
///
/// Combines:
/// 1. **Giphy V1 API (`api.giphy.com/v1`)** & **Tenor V2 API (`tenor.googleapis.com/v2`)**
///    for live GIF trending, category browsing, GIF search, and transparent sticker search
///    when configured via `--dart-define=GIPHY_API_KEY=...` or `--dart-define=TENOR_API_KEY=...`,
///    with graceful curated fallback when unconfigured or offline.
/// 2. **Google Noto Animated Emoji (`fonts.gstatic.com/s/e/notoemoji`)** (Apache 2.0)
///    for high-resolution 512px transparent animated stickers.
/// 3. **OpenMoji (`cdn.jsdelivr.net/gh/hfg-gmuend/openmoji`)** (CC BY-SA 4.0)
///    for complete open-source vector/PNG stickers across all 500+ Unicode emojis
///    and bilingual (English & Indonesian) keyword search.
class ChatStickerGifService {
  ChatStickerGifService({
    Dio? dio,
    String? giphyApiKey,
    String? tenorApiKey,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 8),
               receiveTimeout: const Duration(seconds: 8),
             ),
           ),
       _giphyApiKey = giphyApiKey ?? _defaultGiphyApiKey,
       _tenorApiKey = tenorApiKey ?? _defaultTenorApiKey;

  final Dio _dio;
  final String _giphyApiKey;
  final String _tenorApiKey;

  bool _giphyAuthFailed = false;
  bool _tenorAuthFailed = false;

  static const String _tenorBaseUrl = 'https://tenor.googleapis.com/v2';
  static const String _tenorClientKey = 'slera_app';
  static const String _defaultTenorApiKey = String.fromEnvironment(
    'TENOR_API_KEY',
    defaultValue: '',
  );

  static const String _giphyBaseUrl = 'https://api.giphy.com/v1';
  static const String _defaultGiphyApiKey = String.fromEnvironment(
    'GIPHY_API_KEY',
    defaultValue: '',
  );

  bool get _canUseGiphy => _giphyApiKey.trim().isNotEmpty && !_giphyAuthFailed;
  bool get _canUseTenor => _tenorApiKey.trim().isNotEmpty && !_tenorAuthFailed;

  /// Whether at least one live GIF/sticker API key is active for this session.
  bool get hasLiveGifProvider => _canUseGiphy || _canUseTenor;

  void _handleProviderError(String provider, String method, Object error) {
    if (error is DioException) {
      final statusCode = error.response?.statusCode;
      if (statusCode == 401 || statusCode == 403) {
        if (provider == 'giphy') {
          _giphyAuthFailed = true;
        } else if (provider == 'tenor') {
          _tenorAuthFailed = true;
        }
        debugPrint(
          '[ChatStickerGifService] $provider disabled after HTTP $statusCode in $method',
        );
        return;
      }
    }
    debugPrint('[ChatStickerGifService] $method ($provider) fallback: $error');
  }

  /// Available open-source sticker pack categories.
  static const List<ChatStickerPackInfo> stickerPacks = [
    ChatStickerPackInfo(
      id: 'animated_reactions',
      title: 'Noto Animated',
      iconEmoji: '🔥',
    ),
    ChatStickerPackInfo(
      id: 'chef_kitchen',
      title: 'Chef & Kitchen',
      iconEmoji: '👨‍🍳',
    ),
    ChatStickerPackInfo(
      id: 'food_drinks',
      title: 'Food & Drinks',
      iconEmoji: '🍕',
    ),
    ChatStickerPackInfo(
      id: 'gestures_love',
      title: 'Gestures & Love',
      iconEmoji: '👍',
    ),
    ChatStickerPackInfo(id: 'animals_cute', title: 'Animals', iconEmoji: '🐱'),
    ChatStickerPackInfo(
      id: 'celebration',
      title: 'Party & Fun',
      iconEmoji: '🎉',
    ),
  ];

  /// Converts a Unicode emoji string to its Google Noto Emoji hex codepoint path
  /// (lowercase, joined by `_`, with variation selector `fe0f` removed).
  static String emojiToNotoCodepoint(String emoji) {
    final runes = emoji.runes
        .where((r) => r != 0xFE0F)
        .map((r) => r.toRadixString(16).toLowerCase())
        .toList();
    return runes.join('_');
  }

  /// Converts a Unicode emoji string to its OpenMoji hex codepoint filename
  /// (uppercase, joined by `-`, with `FE0F` stripped for single codepoints).
  static String emojiToOpenMojiCodepoint(String emoji) {
    final allRunes = emoji.runes.toList();
    final filtered = allRunes.contains(0x200D)
        ? allRunes
        : allRunes.where((r) => r != 0xFE0F).toList();
    return filtered.map((r) => r.toRadixString(16).toUpperCase()).join('-');
  }

  /// Builds a 512x512 animated sticker URL from Google Noto Animated Emoji (Apache 2.0).
  static String notoAnimatedStickerUrl(String codepoint) =>
      'https://fonts.gstatic.com/s/e/notoemoji/latest/$codepoint/512.gif';

  /// Builds a 618x618 transparent PNG sticker URL from OpenMoji (CC BY-SA 4.0).
  static String openMojiStickerUrl(String codepoint) =>
      'https://cdn.jsdelivr.net/gh/hfg-gmuend/openmoji@latest/color/618x618/$codepoint.png';

  // ── Built-In Open-Source Sticker Catalog (Noto Animated + OpenMoji) ──

  static final List<ChatSticker> openSourceStickers = [
    // 1. Noto Animated Reactions Pack (Google Noto Animated Emoji 512px transparent GIFs)
    ChatSticker(
      id: 'noto_joy_tears',
      name: 'Tears of Joy',
      packName: 'animated_reactions',
      imageUrl: notoAnimatedStickerUrl('1f602'),
      tags: [
        'laugh',
        'lol',
        'funny',
        'joy',
        'happy',
        'ketawa',
        'lucu',
        'ngakak',
      ],
    ),
    ChatSticker(
      id: 'noto_rofl',
      name: 'Rolling on the Floor Laughing',
      packName: 'animated_reactions',
      imageUrl: notoAnimatedStickerUrl('1f923'),
      tags: ['rofl', 'laugh', 'lmao', 'funny', 'ketawa', 'ngakak'],
    ),
    ChatSticker(
      id: 'noto_heart_eyes',
      name: 'Heart Eyes Love',
      packName: 'animated_reactions',
      imageUrl: notoAnimatedStickerUrl('1f60d'),
      tags: ['love', 'heart', 'adore', 'cute', 'cinta', 'suka', 'sayang'],
    ),
    ChatSticker(
      id: 'noto_smiling_hearts',
      name: 'Smiling with Hearts',
      packName: 'animated_reactions',
      imageUrl: notoAnimatedStickerUrl('1f970'),
      tags: ['love', 'affection', 'sweet', 'warm', 'sayang', 'cinta', 'manis'],
    ),
    ChatSticker(
      id: 'noto_star_struck',
      name: 'Star Struck Amazing',
      packName: 'animated_reactions',
      imageUrl: notoAnimatedStickerUrl('1f929'),
      tags: ['star', 'amazing', 'wow', 'awesome', 'keren', 'kagum', 'hebat'],
    ),
    ChatSticker(
      id: 'noto_mind_blown',
      name: 'Exploding Head Mind Blown',
      packName: 'animated_reactions',
      imageUrl: notoAnimatedStickerUrl('1f92f'),
      tags: ['mind blown', 'shock', 'wow', 'crazy', 'kaget', 'gila'],
    ),
    ChatSticker(
      id: 'noto_drooling',
      name: 'Drooling Face Yummy',
      packName: 'animated_reactions',
      imageUrl: notoAnimatedStickerUrl('1f924'),
      tags: [
        'drool',
        'yummy',
        'hungry',
        'delicious',
        'ngiler',
        'lapar',
        'enak',
      ],
    ),
    ChatSticker(
      id: 'noto_yum_savoring',
      name: 'Face Savoring Delicious Food',
      packName: 'animated_reactions',
      imageUrl: notoAnimatedStickerUrl('1f60b'),
      tags: ['yum', 'delicious', 'tasty', 'food', 'enak', 'lezat', 'mantap'],
    ),
    ChatSticker(
      id: 'noto_sunglasses_cool',
      name: 'Smiling with Sunglasses',
      packName: 'animated_reactions',
      imageUrl: notoAnimatedStickerUrl('1f60e'),
      tags: ['cool', 'chill', 'boss', 'sunglasses', 'keren', 'santai'],
    ),
    ChatSticker(
      id: 'noto_thinking',
      name: 'Thinking Face',
      packName: 'animated_reactions',
      imageUrl: notoAnimatedStickerUrl('1f914'),
      tags: ['think', 'hmm', 'idea', 'question', 'mikir', 'bingung'],
    ),
    ChatSticker(
      id: 'noto_crying_loudly',
      name: 'Loudly Crying Face',
      packName: 'animated_reactions',
      imageUrl: notoAnimatedStickerUrl('1f62d'),
      tags: ['cry', 'sad', 'tears', 'sob', 'nangis', 'sedih'],
    ),
    ChatSticker(
      id: 'noto_scream_fear',
      name: 'Face Screaming in Fear',
      packName: 'animated_reactions',
      imageUrl: notoAnimatedStickerUrl('1f631'),
      tags: ['scream', 'omg', 'shock', 'fear', 'kaget', 'takut'],
    ),
    ChatSticker(
      id: 'noto_pleading_eyes',
      name: 'Pleading Puppy Eyes',
      packName: 'animated_reactions',
      imageUrl: notoAnimatedStickerUrl('1f97a'),
      tags: ['please', 'cute', 'beg', 'puppy', 'tolong', 'memohon'],
    ),
    ChatSticker(
      id: 'noto_sleeping_zzz',
      name: 'Sleeping Face Zzz',
      packName: 'animated_reactions',
      imageUrl: notoAnimatedStickerUrl('1f634'),
      tags: ['sleep', 'tired', 'night', 'zzz', 'tidur', 'ngantuk'],
    ),
    ChatSticker(
      id: 'noto_melting_face',
      name: 'Melting Face',
      packName: 'animated_reactions',
      imageUrl: notoAnimatedStickerUrl('1fae0'),
      tags: ['melt', 'hot', 'awkward', 'meleleh', 'panas'],
    ),
    ChatSticker(
      id: 'noto_saluting_face',
      name: 'Saluting Face Respect',
      packName: 'animated_reactions',
      imageUrl: notoAnimatedStickerUrl('1fae1'),
      tags: ['salute', 'respect', 'yes chef', 'siap', 'hormat'],
    ),

    // 2. Chef & Kitchen Pack (Noto Animated + OpenMoji Kitchen Stickers)
    ChatSticker(
      id: 'kitchen_noto_fire',
      name: 'Cooking Fire Flame',
      packName: 'chef_kitchen',
      imageUrl: notoAnimatedStickerUrl('1f525'),
      tags: ['fire', 'flame', 'hot', 'lit', 'cook', 'api', 'panas', 'masak'],
    ),
    ChatSticker(
      id: 'kitchen_openmoji_chef_man',
      name: 'Master Chef',
      packName: 'chef_kitchen',
      imageUrl: openMojiStickerUrl('1F468-200D-1F373'),
      tags: ['chef', 'cook', 'kitchen', 'koki', 'masak', 'dapur'],
    ),
    ChatSticker(
      id: 'kitchen_openmoji_chef_woman',
      name: 'Head Chef',
      packName: 'chef_kitchen',
      imageUrl: openMojiStickerUrl('1F469-200D-1F373'),
      tags: ['chef', 'cook', 'kitchen', 'koki', 'masak', 'dapur'],
    ),
    ChatSticker(
      id: 'kitchen_openmoji_frying_pan',
      name: 'Skillet Frying Egg',
      packName: 'chef_kitchen',
      imageUrl: openMojiStickerUrl('1F373'),
      tags: [
        'pan',
        'fry',
        'egg',
        'breakfast',
        'cook',
        'wajan',
        'telur',
        'masak',
      ],
    ),
    ChatSticker(
      id: 'kitchen_openmoji_stew_pot',
      name: 'Steaming Pot of Food',
      packName: 'chef_kitchen',
      imageUrl: openMojiStickerUrl('1F372'),
      tags: ['pot', 'soup', 'stew', 'simmer', 'panci', 'sup', 'kuah'],
    ),
    ChatSticker(
      id: 'kitchen_openmoji_knife',
      name: 'Chef Kitchen Knife',
      packName: 'chef_kitchen',
      imageUrl: openMojiStickerUrl('1F52A'),
      tags: ['knife', 'chop', 'slice', 'prep', 'pisau', 'potong'],
    ),
    ChatSticker(
      id: 'kitchen_openmoji_salt',
      name: 'Salt Shaker Seasoning',
      packName: 'chef_kitchen',
      imageUrl: openMojiStickerUrl('1F9C2'),
      tags: ['salt', 'seasoning', 'spice', 'garam', 'bumbu'],
    ),
    ChatSticker(
      id: 'kitchen_openmoji_timer',
      name: 'Kitchen Timer Clock',
      packName: 'chef_kitchen',
      imageUrl: openMojiStickerUrl('23F2'),
      tags: ['timer', 'clock', 'bake', 'time', 'waktu', 'jam'],
    ),
    ChatSticker(
      id: 'kitchen_openmoji_cart',
      name: 'Grocery Shopping Cart',
      packName: 'chef_kitchen',
      imageUrl: openMojiStickerUrl('1F6D2'),
      tags: ['shopping', 'cart', 'grocery', 'market', 'belanja', 'keranjang'],
    ),
    ChatSticker(
      id: 'kitchen_openmoji_cutlery',
      name: 'Fork and Knife with Plate',
      packName: 'chef_kitchen',
      imageUrl: openMojiStickerUrl('1F37D'),
      tags: ['plate', 'dinner', 'meal', 'eat', 'piring', 'makan'],
    ),
    ChatSticker(
      id: 'kitchen_openmoji_chili',
      name: 'Spicy Hot Pepper',
      packName: 'chef_kitchen',
      imageUrl: openMojiStickerUrl('1F336'),
      tags: ['spicy', 'chili', 'pepper', 'hot', 'pedas', 'cabai', 'sambal'],
    ),
    ChatSticker(
      id: 'kitchen_openmoji_garlic',
      name: 'Fresh Garlic Bulb',
      packName: 'chef_kitchen',
      imageUrl: openMojiStickerUrl('1F9C4'),
      tags: ['garlic', 'aroma', 'spice', 'bawang putih', 'bumbu'],
    ),

    // 3. Food & Drinks Pack (Noto Animated + OpenMoji Food Stickers)
    ChatSticker(
      id: 'food_noto_coffee',
      name: 'Hot Steaming Coffee',
      packName: 'food_drinks',
      imageUrl: notoAnimatedStickerUrl('2615'),
      tags: ['coffee', 'tea', 'morning', 'hot', 'kopi', 'teh', 'pagi'],
    ),
    ChatSticker(
      id: 'food_noto_birthday_cake',
      name: 'Birthday Cake Candles',
      packName: 'food_drinks',
      imageUrl: notoAnimatedStickerUrl('1f382'),
      tags: ['cake', 'birthday', 'sweet', 'dessert', 'kue', 'ulang tahun'],
    ),
    ChatSticker(
      id: 'food_noto_clinking_beers',
      name: 'Clinking Drinks Cheers',
      packName: 'food_drinks',
      imageUrl: notoAnimatedStickerUrl('1f37b'),
      tags: ['cheers', 'drinks', 'party', 'minum', 'bersulang'],
    ),
    ChatSticker(
      id: 'food_openmoji_pizza',
      name: 'Pepperoni Pizza Slice',
      packName: 'food_drinks',
      imageUrl: openMojiStickerUrl('1F355'),
      tags: ['pizza', 'cheese', 'slice', 'italian', 'keju', 'makan'],
    ),
    ChatSticker(
      id: 'food_openmoji_burger',
      name: 'Classic Cheeseburger',
      packName: 'food_drinks',
      imageUrl: openMojiStickerUrl('1F354'),
      tags: ['burger', 'beef', 'fast food', 'cheese', 'roti'],
    ),
    ChatSticker(
      id: 'food_openmoji_ramen',
      name: 'Steaming Ramen Noodle Bowl',
      packName: 'food_drinks',
      imageUrl: openMojiStickerUrl('1F35C'),
      tags: ['ramen', 'noodles', 'soup', 'mie', 'bakso', 'kuah'],
    ),
    ChatSticker(
      id: 'food_openmoji_sushi',
      name: 'Fresh Sushi Platter',
      packName: 'food_drinks',
      imageUrl: openMojiStickerUrl('1F363'),
      tags: ['sushi', 'salmon', 'japanese', 'fish', 'ikan'],
    ),
    ChatSticker(
      id: 'food_openmoji_taco',
      name: 'Crispy Mexican Taco',
      packName: 'food_drinks',
      imageUrl: openMojiStickerUrl('1F32E'),
      tags: ['taco', 'mexican', 'salsa', 'snack'],
    ),
    ChatSticker(
      id: 'food_openmoji_avocado',
      name: 'Fresh Avocado Half',
      packName: 'food_drinks',
      imageUrl: openMojiStickerUrl('1F951'),
      tags: ['avocado', 'healthy', 'vegan', 'salad', 'alpukat', 'sehat'],
    ),
    ChatSticker(
      id: 'food_openmoji_croissant',
      name: 'Golden Butter Croissant',
      packName: 'food_drinks',
      imageUrl: openMojiStickerUrl('1F950'),
      tags: ['croissant', 'bakery', 'pastry', 'bread', 'roti', 'sarapan'],
    ),
    ChatSticker(
      id: 'food_openmoji_pancakes',
      name: 'Fluffy Maple Pancakes',
      packName: 'food_drinks',
      imageUrl: openMojiStickerUrl('1F95E'),
      tags: ['pancake', 'breakfast', 'syrup', 'sweet', 'sarapan', 'manis'],
    ),
    ChatSticker(
      id: 'food_openmoji_boba',
      name: 'Bubble Milk Tea Boba',
      packName: 'food_drinks',
      imageUrl: openMojiStickerUrl('1F9CB'),
      tags: ['boba', 'bubble tea', 'milk tea', 'drink', 'minuman', 'manis'],
    ),
    ChatSticker(
      id: 'food_openmoji_icecream',
      name: 'Soft Serve Ice Cream',
      packName: 'food_drinks',
      imageUrl: openMojiStickerUrl('1F366'),
      tags: ['ice cream', 'dessert', 'sweet', 'cold', 'es krim', 'manis'],
    ),
    ChatSticker(
      id: 'food_openmoji_donut',
      name: 'Sprinkle Glazed Donut',
      packName: 'food_drinks',
      imageUrl: openMojiStickerUrl('1F369'),
      tags: ['donut', 'doughnut', 'sweet', 'snack', 'donat', 'kue'],
    ),
    ChatSticker(
      id: 'food_openmoji_salad',
      name: 'Fresh Garden Green Salad',
      packName: 'food_drinks',
      imageUrl: openMojiStickerUrl('1F957'),
      tags: ['salad', 'healthy', 'vegetables', 'diet', 'sayur', 'sehat'],
    ),
    ChatSticker(
      id: 'food_openmoji_steak',
      name: 'Prime Cut Steak Meat',
      packName: 'food_drinks',
      imageUrl: openMojiStickerUrl('1F969'),
      tags: ['steak', 'meat', 'beef', 'grill', 'bbq', 'daging', 'sapi'],
    ),

    // 4. Gestures & Love Pack (Noto Animated Stickers)
    ChatSticker(
      id: 'gesture_noto_thumbs_up',
      name: 'Thumbs Up Approved',
      packName: 'gestures_love',
      imageUrl: notoAnimatedStickerUrl('1f44d'),
      tags: [
        'thumbs up',
        'like',
        'good',
        'ok',
        'yes',
        'mantap',
        'setuju',
        'oke',
      ],
    ),
    ChatSticker(
      id: 'gesture_noto_clap',
      name: 'Clapping Hands Bravo',
      packName: 'gestures_love',
      imageUrl: notoAnimatedStickerUrl('1f44f'),
      tags: ['clap', 'applause', 'bravo', 'great', 'tepuk tangan', 'hebat'],
    ),
    ChatSticker(
      id: 'gesture_noto_folded_hands',
      name: 'Folded Hands Thank You',
      packName: 'gestures_love',
      imageUrl: notoAnimatedStickerUrl('1f64f'),
      tags: [
        'pray',
        'thanks',
        'thank you',
        'please',
        'terima kasih',
        'makasih',
        'doa',
      ],
    ),
    ChatSticker(
      id: 'gesture_noto_wave',
      name: 'Waving Hand Hello',
      packName: 'gestures_love',
      imageUrl: notoAnimatedStickerUrl('1f44b'),
      tags: ['wave', 'hello', 'hi', 'bye', 'halo', 'hai', 'dadah'],
    ),
    ChatSticker(
      id: 'gesture_noto_muscle',
      name: 'Flexed Biceps Strong',
      packName: 'gestures_love',
      imageUrl: notoAnimatedStickerUrl('1f4aa'),
      tags: ['strong', 'muscle', 'power', 'gym', 'kuat', 'semangat'],
    ),
    ChatSticker(
      id: 'gesture_noto_red_heart',
      name: 'Beating Red Heart',
      packName: 'gestures_love',
      imageUrl: notoAnimatedStickerUrl('2764'),
      tags: ['heart', 'love', 'red', 'hati', 'cinta', 'sayang'],
    ),
    ChatSticker(
      id: 'gesture_noto_heart_fire',
      name: 'Heart on Fire Passion',
      packName: 'gestures_love',
      imageUrl: notoAnimatedStickerUrl('2764_200d_1f525'),
      tags: ['heart', 'fire', 'passion', 'love', 'cinta', 'membara'],
    ),
    ChatSticker(
      id: 'gesture_noto_100',
      name: 'Hundred Points Perfect',
      packName: 'gestures_love',
      imageUrl: notoAnimatedStickerUrl('1f4af'),
      tags: ['100', 'perfect', 'score', 'best', 'sempurna', 'mantap'],
    ),

    // 5. Animals & Cute Pack (Noto Animated + OpenMoji)
    ChatSticker(
      id: 'animal_noto_cat_joy',
      name: 'Cat with Tears of Joy',
      packName: 'animals_cute',
      imageUrl: notoAnimatedStickerUrl('1f639'),
      tags: ['cat', 'laugh', 'kitty', 'funny', 'kucing', 'lucu'],
    ),
    ChatSticker(
      id: 'animal_noto_cat_heart',
      name: 'Heart Eyes Cat',
      packName: 'animals_cute',
      imageUrl: notoAnimatedStickerUrl('1f63b'),
      tags: ['cat', 'love', 'cute', 'kitty', 'kucing', 'gemas'],
    ),
    ChatSticker(
      id: 'animal_noto_dog',
      name: 'Happy Puppy Dog',
      packName: 'animals_cute',
      imageUrl: notoAnimatedStickerUrl('1f436'),
      tags: ['dog', 'puppy', 'pet', 'cute', 'anjing', 'lucu'],
    ),
    ChatSticker(
      id: 'animal_noto_turtle',
      name: 'Cute Walking Turtle',
      packName: 'animals_cute',
      imageUrl: notoAnimatedStickerUrl('1f422'),
      tags: ['turtle', 'slow', 'cute', 'kura-kura'],
    ),
    ChatSticker(
      id: 'animal_noto_bee',
      name: 'Busy Honeybee',
      packName: 'animals_cute',
      imageUrl: notoAnimatedStickerUrl('1f41d'),
      tags: ['bee', 'honey', 'buzz', 'lebah', 'madu'],
    ),
    ChatSticker(
      id: 'animal_openmoji_penguin',
      name: 'Cute Penguin',
      packName: 'animals_cute',
      imageUrl: openMojiStickerUrl('1F427'),
      tags: ['penguin', 'cute', 'bird', 'cold', 'pinguin'],
    ),
    ChatSticker(
      id: 'animal_openmoji_panda',
      name: 'Adorable Panda',
      packName: 'animals_cute',
      imageUrl: openMojiStickerUrl('1F43C'),
      tags: ['panda', 'bear', 'cute', 'bamboo', 'lucu'],
    ),
    ChatSticker(
      id: 'animal_openmoji_fox',
      name: 'Clever Fox',
      packName: 'animals_cute',
      imageUrl: openMojiStickerUrl('1F98A'),
      tags: ['fox', 'cute', 'orange', 'rubah'],
    ),

    // 6. Celebration & Party Pack (Noto Animated Stickers)
    ChatSticker(
      id: 'party_noto_popper',
      name: 'Party Popper Confetti',
      packName: 'celebration',
      imageUrl: notoAnimatedStickerUrl('1f389'),
      tags: ['party', 'celebrate', 'congrats', 'confetti', 'pesta', 'selamat'],
    ),
    ChatSticker(
      id: 'party_noto_face',
      name: 'Partying Face Celebration',
      packName: 'celebration',
      imageUrl: notoAnimatedStickerUrl('1f973'),
      tags: [
        'party',
        'birthday',
        'celebrate',
        'yay',
        'pesta',
        'ulang tahun',
        'hore',
      ],
    ),
    ChatSticker(
      id: 'party_noto_confetti_ball',
      name: 'Confetti Ball',
      packName: 'celebration',
      imageUrl: notoAnimatedStickerUrl('1f38a'),
      tags: ['confetti', 'party', 'festival', 'celebrate', 'pesta', 'meriah'],
    ),
    ChatSticker(
      id: 'party_noto_sparkles',
      name: 'Glowing Sparkles Magic',
      packName: 'celebration',
      imageUrl: notoAnimatedStickerUrl('2728'),
      tags: ['sparkles', 'magic', 'shine', 'clean', 'kilau', 'ajaib'],
    ),
    ChatSticker(
      id: 'party_noto_trophy',
      name: 'Golden Winner Trophy',
      packName: 'celebration',
      imageUrl: notoAnimatedStickerUrl('1f3c6'),
      tags: [
        'trophy',
        'winner',
        'champion',
        'gold',
        'piala',
        'juara',
        'menang',
      ],
    ),
    ChatSticker(
      id: 'party_noto_rocket',
      name: 'Launching Rocket',
      packName: 'celebration',
      imageUrl: notoAnimatedStickerUrl('1f680'),
      tags: ['rocket', 'launch', 'fast', 'go', 'roket', 'meluncur'],
    ),
    ChatSticker(
      id: 'party_noto_clinking_glasses',
      name: 'Clinking Champagne Glasses',
      packName: 'celebration',
      imageUrl: notoAnimatedStickerUrl('1f942'),
      tags: [
        'cheers',
        'toast',
        'celebrate',
        'new year',
        'bersulang',
        'selamat',
      ],
    ),
    ChatSticker(
      id: 'party_noto_crown',
      name: 'Royal Golden Crown',
      packName: 'celebration',
      imageUrl: notoAnimatedStickerUrl('1f451'),
      tags: ['crown', 'king', 'queen', 'royal', 'mahkota', 'raja'],
    ),
  ];

  // ── Curated Fallback GIF Catalog (Used when offline or as initial seed) ──

  static const List<ChatGif> fallbackGifs = [
    ChatGif(
      id: 'gif_chef_cooking',
      title: 'Chef Flambé Flame',
      url: 'https://media.giphy.com/media/xUPGcl3ijl0vAEyIDK/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/xUPGcl3ijl0vAEyIDK/200w.gif',
      category: 'Cooking',
      tags: ['cooking', 'flame', 'chef', 'fire', 'masak', 'api'],
    ),
    ChatGif(
      id: 'gif_salt_bae',
      title: 'Seasoning with Style',
      url: 'https://media.giphy.com/media/3o7P4F86TAI9Kz7XYk/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/3o7P4F86TAI9Kz7XYk/200w.gif',
      category: 'Cooking',
      tags: ['salt', 'seasoning', 'chef', 'garam', 'bumbu', 'style'],
    ),
    ChatGif(
      id: 'gif_pizza_pull',
      title: 'Melted Cheese Pull',
      url: 'https://media.giphy.com/media/4ayiIWaq2VULC/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/4ayiIWaq2VULC/200w.gif',
      category: 'Food',
      tags: ['pizza', 'cheese', 'pull', 'keju', 'lezat', 'makan'],
    ),
    ChatGif(
      id: 'gif_cat_chef',
      title: 'Kitten Cooking Master',
      url: 'https://media.giphy.com/media/unQ3IJU2RG7DO/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/unQ3IJU2RG7DO/200w.gif',
      category: 'Cooking',
      tags: ['cat', 'kitten', 'cook', 'kucing', 'lucu', 'cute'],
    ),
    ChatGif(
      id: 'gif_mind_blown',
      title: 'Mind Blown Explosion',
      url: 'https://media.giphy.com/media/26ufdipQqU2lhNA4g/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/26ufdipQqU2lhNA4g/200w.gif',
      category: 'Reactions',
      tags: ['mind blown', 'shock', 'wow', 'kaget', 'gila', 'reaction'],
    ),
    ChatGif(
      id: 'gif_celebrate_confetti',
      title: 'Party Confetti Celebration',
      url: 'https://media.giphy.com/media/artj92V8o75VPL7AeQ/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/artj92V8o75VPL7AeQ/200w.gif',
      category: 'Celebration',
      tags: ['party', 'confetti', 'yay', 'pesta', 'selamat', 'hore'],
    ),
    ChatGif(
      id: 'gif_cheers_glasses',
      title: 'Glasses Clink Cheers',
      url: 'https://media.giphy.com/media/Zw3oBUuIg23EWuxv2C/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/Zw3oBUuIg23EWuxv2C/200w.gif',
      category: 'Celebration',
      tags: ['cheers', 'toast', 'drink', 'minum', 'tos', 'celebrate'],
    ),
    ChatGif(
      id: 'gif_thumbs_up_great',
      title: 'Approved Thumbs Up',
      url: 'https://media.giphy.com/media/111ebonMs90YLu/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/111ebonMs90YLu/200w.gif',
      category: 'Reactions',
      tags: ['thumbs up', 'good', 'agree', 'mantap', 'setuju', 'keren'],
    ),
    ChatGif(
      id: 'gif_drooling_homer',
      title: 'Drooling for Food',
      url: 'https://media.giphy.com/media/Zk9mW5OmXTz9e/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/Zk9mW5OmXTz9e/200w.gif',
      category: 'Reactions',
      tags: ['drool', 'hungry', 'food', 'ngiler', 'lapar', 'lezat'],
    ),
    ChatGif(
      id: 'gif_baking_cookies',
      title: 'Oven Fresh Cookies',
      url: 'https://media.giphy.com/media/3oEdv5e5Zd2eeoxyeQ/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/3oEdv5e5Zd2eeoxyeQ/200w.gif',
      category: 'Cooking',
      tags: ['baking', 'cookies', 'oven', 'kue', 'cokelat', 'manis'],
    ),
    ChatGif(
      id: 'gif_coffee_pour',
      title: 'Satisfying Latte Art Pour',
      url: 'https://media.giphy.com/media/d9NCTvsOC0D9adDVqQ/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/d9NCTvsOC0D9adDVqQ/200w.gif',
      category: 'Food',
      tags: ['coffee', 'latte', 'art', 'kopi', 'barista', 'santai'],
    ),
    ChatGif(
      id: 'gif_dancing_taco',
      title: 'Happy Dancing Food',
      url: 'https://media.giphy.com/media/EsDCYBUQM0KlO/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/EsDCYBUQM0KlO/200w.gif',
      category: 'Celebration',
      tags: ['dance', 'taco', 'happy', 'joget', 'lucu', 'taco'],
    ),
  ];

  // ── Live Remote GIF API Methods ───────────────────────────────────

  /// Fetches live trending GIFs from Giphy / Tenor v2 API when configured,
  /// otherwise returns curated [fallbackGifs] without making network calls.
  Future<List<ChatGif>> fetchTrendingGifs({int limit = 30}) async {
    if (!hasLiveGifProvider) {
      return fallbackGifs;
    }

    if (_canUseGiphy) {
      try {
        final response = await _dio.get<Map<String, dynamic>>(
          '$_giphyBaseUrl/gifs/trending',
          queryParameters: {
            'api_key': _giphyApiKey,
            'limit': limit,
            'rating': 'pg-13',
          },
        );
        if (response.data != null) {
          final parsed = parseGiphyGifResponse(
            response.data!,
            category: 'Trending',
          );
          if (parsed.isNotEmpty) return parsed;
        }
      } catch (e) {
        _handleProviderError('giphy', 'fetchTrendingGifs', e);
      }
    }

    if (_canUseTenor) {
      try {
        final response = await _dio.get<Map<String, dynamic>>(
          '$_tenorBaseUrl/featured',
          queryParameters: {
            'key': _tenorApiKey,
            'client_key': _tenorClientKey,
            'limit': limit,
            'media_filter': 'gif,tinygif,nanogif',
            'contentfilter': 'medium',
          },
        );
        if (response.data != null) {
          final parsed = parseTenorGifResponse(
            response.data!,
            category: 'Trending',
          );
          if (parsed.isNotEmpty) return parsed;
        }
      } catch (e) {
        _handleProviderError('tenor', 'fetchTrendingGifs', e);
      }
    }

    return fallbackGifs;
  }

  /// Searches live GIFs by query or category from Giphy / Tenor v2 API,
  /// falling back to token/category-aware filtering over [fallbackGifs].
  Future<List<ChatGif>> searchGifs(
    String query, {
    String category = 'Search',
    int limit = 30,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return fetchTrendingGifs(limit: limit);
    }

    if (_canUseGiphy) {
      try {
        final response = await _dio.get<Map<String, dynamic>>(
          '$_giphyBaseUrl/gifs/search',
          queryParameters: {
            'api_key': _giphyApiKey,
            'q': trimmed,
            'limit': limit,
            'rating': 'pg-13',
          },
        );
        if (response.data != null) {
          final parsed = parseGiphyGifResponse(
            response.data!,
            category: category,
          );
          if (parsed.isNotEmpty) return parsed;
        }
      } catch (e) {
        _handleProviderError('giphy', 'searchGifs', e);
      }
    }

    if (_canUseTenor) {
      try {
        final response = await _dio.get<Map<String, dynamic>>(
          '$_tenorBaseUrl/search',
          queryParameters: {
            'key': _tenorApiKey,
            'client_key': _tenorClientKey,
            'q': trimmed,
            'limit': limit,
            'media_filter': 'gif,tinygif,nanogif',
            'contentfilter': 'medium',
          },
        );
        if (response.data != null) {
          final parsed = parseTenorGifResponse(
            response.data!,
            category: category,
          );
          if (parsed.isNotEmpty) return parsed;
        }
      } catch (e) {
        _handleProviderError('tenor', 'searchGifs', e);
      }
    }

    return filterFallbackGifs(trimmed, category: category);
  }

  static bool _matchesGifTerm(ChatGif gif, String term) {
    if (gif.title.toLowerCase().contains(term)) return true;
    if (gif.category.toLowerCase().contains(term)) return true;
    return gif.tags.any((t) => t.toLowerCase().contains(term));
  }

  /// Filters curated [fallbackGifs] by [query] (full phrase or tokens) and/or [category].
  static List<ChatGif> filterFallbackGifs(String query, {String? category}) {
    final qLower = query.trim().toLowerCase();
    final rawCategory = category?.trim().toLowerCase();
    const metaCategories = {'search', 'trending', 'all', 'fav', 'recent'};
    final categoryLower =
        (rawCategory != null &&
            rawCategory.isNotEmpty &&
            !metaCategories.contains(rawCategory))
        ? rawCategory
        : null;

    if (qLower.isEmpty) {
      if (categoryLower == null) return fallbackGifs;
      return fallbackGifs
          .where((g) => g.category.toLowerCase() == categoryLower)
          .toList();
    }

    final tokens = qLower
        .split(_whitespaceRegex)
        .where((w) => w.isNotEmpty)
        .toList();

    return fallbackGifs.where((g) {
      if (categoryLower != null && g.category.toLowerCase() == categoryLower) {
        return true;
      }
      if (_matchesGifTerm(g, qLower)) return true;
      if (tokens.length > 1) {
        return tokens.any((tok) => _matchesGifTerm(g, tok));
      }
      return false;
    }).toList();
  }

  // ── Live & Open-Source Sticker Search Methods ─────────────────────

  /// Searches open-source stickers (Noto Animated + OpenMoji 500+ Unicode catalog)
  /// AND live remote Giphy/Tenor v2 transparent stickers when configured.
  Future<List<ChatSticker>> searchStickers(
    String query, {
    int limit = 36,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return openSourceStickers;
    }

    final qLower = trimmed.toLowerCase();

    // 1. Match built-in curated open-source stickers first
    final curatedMatches = openSourceStickers.where((s) {
      if (s.name.toLowerCase().contains(qLower)) return true;
      if (s.packName.toLowerCase().contains(qLower)) return true;
      return s.tags.any((t) => t.toLowerCase().contains(qLower));
    }).toList();

    // 2. Dynamically resolve matching emojis from ChatEmojiDataset (500+ emojis)
    // into OpenMoji transparent 618x618 PNG stickers!
    final matchingEmojis = ChatEmojiDataset.search(trimmed);
    final existingUrls = curatedMatches.map((s) => s.imageUrl).toSet();
    final dynamicOpenMojiMatches = <ChatSticker>[];

    for (final emoji in matchingEmojis.take(24)) {
      final codepoint = emojiToOpenMojiCodepoint(emoji);
      if (codepoint.isEmpty) continue;
      final url = openMojiStickerUrl(codepoint);
      if (existingUrls.contains(url)) continue;
      existingUrls.add(url);
      dynamicOpenMojiMatches.add(
        ChatSticker(
          id: 'openmoji_$codepoint',
          name: '$emoji $trimmed',
          packName: 'OpenMoji',
          imageUrl: url,
          tags: [trimmed, emoji, 'openmoji'],
        ),
      );
    }

    // 3. Query live remote transparent stickers (Giphy / Tenor v2) if configured
    var remoteMatches = <ChatSticker>[];
    if (_canUseGiphy) {
      try {
        final response = await _dio.get<Map<String, dynamic>>(
          '$_giphyBaseUrl/stickers/search',
          queryParameters: {
            'api_key': _giphyApiKey,
            'q': trimmed,
            'limit': 20,
            'rating': 'pg-13',
          },
        );
        if (response.data != null) {
          remoteMatches = parseGiphyStickerResponse(response.data!);
        }
      } catch (e) {
        _handleProviderError('giphy', 'searchStickers', e);
      }
    }
    if (remoteMatches.isEmpty && _canUseTenor) {
      try {
        final response = await _dio.get<Map<String, dynamic>>(
          '$_tenorBaseUrl/search',
          queryParameters: {
            'key': _tenorApiKey,
            'client_key': _tenorClientKey,
            'q': trimmed,
            'limit': 20,
            'searchfilter': 'sticker',
            'media_filter':
                'gif_transparent,tinygif_transparent,webp_transparent,tinygif,gif',
          },
        );
        if (response.data != null) {
          remoteMatches = parseTenorStickerResponse(response.data!);
        }
      } catch (e) {
        _handleProviderError('tenor', 'searchStickers', e);
      }
    }

    return [
      ...curatedMatches,
      ...remoteMatches,
      ...dynamicOpenMojiMatches,
    ].take(limit).toList();
  }

  // ── Pure JSON Response Parsers (Testable) ─────────────────────────

  static Map<dynamic, dynamic>? _extractTenorMediaMap(
    Map<dynamic, dynamic> item,
  ) {
    final mediaFormats = item['media_formats'];
    if (mediaFormats is Map) {
      return mediaFormats;
    }
    final mediaList = item['media'];
    if (mediaList is List && mediaList.isNotEmpty) {
      final first = mediaList.first;
      if (first is Map) {
        return first;
      }
    }
    return null;
  }

  /// Parses Tenor v2 (`media_formats`) or v1 (`media`) GIF JSON payload into [ChatGif] entities.
  static List<ChatGif> parseTenorGifResponse(
    Map<String, dynamic> json, {
    String category = 'Trending',
  }) {
    final results = json['results'];
    if (results is! List) return const [];

    final gifs = <ChatGif>[];
    for (final item in results) {
      if (item is! Map) continue;
      final id = item['id']?.toString() ?? '';
      if (id.isEmpty) continue;

      final rawDesc = (item['content_description'] ?? item['title'] ?? 'GIF')
          .toString();
      final title = rawDesc.trim().isNotEmpty ? rawDesc.trim() : 'GIF';

      String? fullUrl;
      String? previewUrl;

      final mediaMap = _extractTenorMediaMap(item);
      if (mediaMap != null) {
        final gifObj = mediaMap['gif'];
        final tinyGifObj = mediaMap['tinygif'] ?? mediaMap['nanogif'];
        if (gifObj is Map) {
          fullUrl = gifObj['url']?.toString();
        }
        if (tinyGifObj is Map) {
          previewUrl = tinyGifObj['url']?.toString();
        }
      }

      final resolvedUrl = fullUrl ?? previewUrl;
      if (resolvedUrl == null || resolvedUrl.isEmpty) continue;

      gifs.add(
        ChatGif(
          id: 'tenor_$id',
          title: title,
          url: resolvedUrl,
          previewUrl: previewUrl ?? resolvedUrl,
          category: category,
          tags: [
            category.toLowerCase(),
            ...title
                .toLowerCase()
                .split(_whitespaceRegex)
                .where((w) => w.length > 2),
          ],
        ),
      );
    }
    return gifs;
  }

  static final RegExp _whitespaceRegex = RegExp(r'\s+');

  /// Parses Tenor v2 (`media_formats`) or v1 (`media`) Sticker JSON payload (`searchfilter=sticker`) into [ChatSticker] entities.
  static List<ChatSticker> parseTenorStickerResponse(
    Map<String, dynamic> json, {
    String packName = 'Tenor Stickers',
  }) {
    final results = json['results'];
    if (results is! List) return const [];

    final stickers = <ChatSticker>[];
    for (final item in results) {
      if (item is! Map) continue;
      final id = item['id']?.toString() ?? '';
      if (id.isEmpty) continue;

      final rawDesc =
          (item['content_description'] ?? item['title'] ?? 'Sticker')
              .toString();
      final name = rawDesc.trim().isNotEmpty ? rawDesc.trim() : 'Sticker';

      String? stickerUrl;
      final mediaMap = _extractTenorMediaMap(item);
      if (mediaMap != null) {
        final transparentObj =
            mediaMap['gif_transparent'] ??
            mediaMap['tinygif_transparent'] ??
            mediaMap['webp_transparent'] ??
            mediaMap['tinygif'] ??
            mediaMap['gif'];
        if (transparentObj is Map) {
          stickerUrl = transparentObj['url']?.toString();
        }
      }

      if (stickerUrl == null || stickerUrl.isEmpty) continue;

      stickers.add(
        ChatSticker(
          id: 'tenor_stk_$id',
          name: name,
          packName: packName,
          imageUrl: stickerUrl,
          tags: name
              .toLowerCase()
              .split(_whitespaceRegex)
              .where((w) => w.length > 2)
              .toList(),
        ),
      );
    }
    return stickers;
  }

  /// Parses Giphy V1 GIF API JSON payload into [ChatGif] entities.
  static List<ChatGif> parseGiphyGifResponse(
    Map<String, dynamic> json, {
    String category = 'Trending',
  }) {
    final data = json['data'];
    if (data is! List) return const [];

    final gifs = <ChatGif>[];
    for (final item in data) {
      if (item is! Map) continue;
      final id = item['id']?.toString() ?? '';
      if (id.isEmpty) continue;

      final rawTitle = (item['title'] ?? 'GIF').toString().trim();
      final title = rawTitle.isNotEmpty ? rawTitle : 'GIF';

      String? fullUrl;
      String? previewUrl;
      final images = item['images'];
      if (images is Map) {
        final downsized = images['downsized'] ?? images['original'];
        final fixedWidth =
            images['fixed_width'] ?? images['preview_gif'] ?? downsized;
        if (downsized is Map) {
          fullUrl = downsized['url']?.toString();
        }
        if (fixedWidth is Map) {
          previewUrl = fixedWidth['url']?.toString();
        }
      }

      final resolvedUrl = fullUrl ?? previewUrl;
      if (resolvedUrl == null || resolvedUrl.isEmpty) continue;

      gifs.add(
        ChatGif(
          id: 'giphy_$id',
          title: title,
          url: resolvedUrl,
          previewUrl: previewUrl ?? resolvedUrl,
          category: category,
          tags: [category.toLowerCase()],
        ),
      );
    }
    return gifs;
  }

  /// Parses Giphy V1 Sticker API JSON payload into [ChatSticker] entities.
  static List<ChatSticker> parseGiphyStickerResponse(
    Map<String, dynamic> json, {
    String packName = 'Giphy Stickers',
  }) {
    final data = json['data'];
    if (data is! List) return const [];

    final stickers = <ChatSticker>[];
    for (final item in data) {
      if (item is! Map) continue;
      final id = item['id']?.toString() ?? '';
      if (id.isEmpty) continue;

      final rawTitle = (item['title'] ?? 'Sticker').toString().trim();
      final name = rawTitle.isNotEmpty ? rawTitle : 'Sticker';

      String? stickerUrl;
      final images = item['images'];
      if (images is Map) {
        final fixed =
            images['fixed_height'] ?? images['downsized'] ?? images['original'];
        if (fixed is Map) {
          stickerUrl = fixed['url']?.toString();
        }
      }

      if (stickerUrl == null || stickerUrl.isEmpty) continue;

      stickers.add(
        ChatSticker(
          id: 'giphy_stk_$id',
          name: name,
          packName: packName,
          imageUrl: stickerUrl,
          tags: [packName.toLowerCase()],
        ),
      );
    }
    return stickers;
  }
}
