import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../features/pantry/domain/entities/pantry_line.dart';
import '../../features/recipe/domain/entities/ingredient_substitution.dart';

class _SubData {
  const _SubData({
    required this.sub,
    required this.ratio,
    required this.note,
    this.savings,
  });

  final String sub;
  final String ratio;
  final String note;
  final double? savings;
}

class IngredientSubstitutionService {
  const IngredientSubstitutionService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  static const Map<String, List<_SubData>> _culinaryDictionary = {
    'beef': [
      _SubData(
        sub: 'Paha Ayam Fillet (Chicken Thigh)',
        ratio: '1:1 ratio',
        note: 'Juicy texture swap ideal for curries, stir-fries, and rendang.',
        savings: 60.0,
      ),
      _SubData(
        sub: 'Jamur Tiram / Portobello',
        ratio: '1:1 ratio (chopped)',
        note: 'Plant-based umami and meaty texture binder with low fat.',
        savings: 75.0,
      ),
      _SubData(
        sub: 'Tempe / Tahu Bacem',
        ratio: '1:1 ratio (cubed)',
        note: 'High-protein economical substitute for hearty stews.',
        savings: 80.0,
      ),
    ],
    'daging sapi': [
      _SubData(
        sub: 'Paha Ayam Fillet (Chicken Thigh)',
        ratio: '1:1 ratio',
        note: 'Tekstur juicy sangat cocok untuk gulai, tumisan, atau rendang.',
        savings: 60.0,
      ),
      _SubData(
        sub: 'Jamur Tiram / Portobello',
        ratio: '1:1 ratio (potong dadu)',
        note: 'Tekstur kenyal kaya rasa umami dengan lemak sangat rendah.',
        savings: 75.0,
      ),
      _SubData(
        sub: 'Tempe / Tahu Bacem',
        ratio: '1:1 ratio (potong dadu)',
        note: 'Sumber protein nabati hemat untuk semur dan gulai.',
        savings: 80.0,
      ),
    ],
    'shallot': [
      _SubData(
        sub: 'Bawang Bombay (Brown Onion)',
        ratio: '1/2 chopped onion per 4 shallots',
        note: 'Sweet aromatic base with ~40% cost reduction in commercial batches.',
        savings: 40.0,
      ),
      _SubData(
        sub: 'Bawang Goreng Tabur',
        ratio: '1 tbsp per 3 fresh shallots',
        note: 'Adds intense aroma directly into sambal or soup bases.',
        savings: 20.0,
      ),
    ],
    'bawang merah': [
      _SubData(
        sub: 'Bawang Bombay (Brown Onion)',
        ratio: '1/2 butir bawang bombay per 4 siung bawang merah',
        note: 'Aroma manis alami dengan efisiensi biaya ~40% untuk batch katering.',
        savings: 40.0,
      ),
      _SubData(
        sub: 'Bawang Goreng Tabur',
        ratio: '1 sdm per 3 siung bawang merah segar',
        note: 'Memberi aroma gurih pekat langsung ke kuah atau tumisan.',
        savings: 20.0,
      ),
    ],
    'butter': [
      _SubData(
        sub: 'Margarine (Margarin)',
        ratio: '1:1 ratio',
        note: 'Plant-based fat substitute for cooking and baking.',
        savings: 50.0,
      ),
      _SubData(
        sub: 'Olive Oil / Vegetable Oil',
        ratio: '3/4 cup Oil per 1 cup Butter',
        note: 'Healthy fat swap for sauteing and roasting.',
        savings: 45.0,
      ),
    ],
    'mentega': [
      _SubData(
        sub: 'Margarin (Margarine)',
        ratio: '1:1 ratio',
        note: 'Alternatif lemak nabati gurih hemat biaya untuk tumisan dan kue.',
        savings: 50.0,
      ),
      _SubData(
        sub: 'Minyak Sayur / Kelapa',
        ratio: '3/4 gelas minyak per 1 gelas mentega',
        note: 'Menjaga kelembapan adonan panggangan dengan biaya lebih terjangkau.',
        savings: 45.0,
      ),
    ],
    'heavy cream': [
      _SubData(
        sub: 'Milk + Butter',
        ratio: '3/4 cup Milk + 1/4 cup Melted Butter (for 1 cup)',
        note: 'Simulates fat content and viscosity for sauces and soups.',
        savings: 40.0,
      ),
      _SubData(
        sub: 'Coconut Milk (Santan)',
        ratio: '1:1 ratio',
        note: 'Provides rich creaminess with a slight coconut aroma.',
        savings: 30.0,
      ),
      _SubData(
        sub: 'Greek Yogurt',
        ratio: '1:1 ratio',
        note: 'Tangy substitute ideal for savory dishes and dips.',
        savings: 15.0,
      ),
    ],
    'santan': [
      _SubData(
        sub: 'Susu Evaporasi (Evaporated Milk)',
        ratio: '1:1 ratio',
        note: 'Tekstur creamy gurih tanpa kolesterol, tahan panas saat dimasak.',
        savings: 15.0,
      ),
      _SubData(
        sub: 'Krimer Nabati / Fibercreme',
        ratio: '1:1 dilarutkan dalam air hangat',
        note: 'Alternatif bubuk tahan lama yang sangat efisien untuk katering.',
        savings: 25.0,
      ),
      _SubData(
        sub: 'Susu UHT Full Cream',
        ratio: '1:1 ratio + 1/2 sdt maizena',
        note: 'Kuah lebih ringan dan manis susu alami.',
        savings: 20.0,
      ),
    ],
    'coconut milk': [
      _SubData(
        sub: 'Evaporated Milk',
        ratio: '1:1 ratio',
        note: 'Rich creamy texture, shelf stable and heat tolerant.',
        savings: 15.0,
      ),
      _SubData(
        sub: 'Milk + Cornstarch',
        ratio: '1 cup milk + 1 tsp cornstarch',
        note: 'Lighter creaminess for soups and curries.',
        savings: 30.0,
      ),
    ],
    'buttermilk': [
      _SubData(
        sub: 'Milk + Lemon Juice',
        ratio: '1 cup Milk + 1 tbsp Lemon Juice or Vinegar',
        note: 'Let sit 5 mins until curdled. Perfect for baking.',
        savings: 25.0,
      ),
      _SubData(
        sub: 'Plain Yogurt',
        ratio: '3/4 cup Yogurt + 1/4 cup Water',
        note: 'Replicates acid and thickness for pancakes and batters.',
        savings: 15.0,
      ),
    ],
    'soy sauce': [
      _SubData(
        sub: 'Tamari',
        ratio: '1:1 ratio',
        note: 'Gluten-free alternative with deep umami flavor.',
      ),
      _SubData(
        sub: 'Worcestershire Sauce + Salt',
        ratio: '1:1 ratio',
        note: 'Rich savory profile with slight tang.',
        savings: 10.0,
      ),
      _SubData(
        sub: 'Coconut Aminos',
        ratio: '1:1 ratio',
        note: 'Slightly sweeter, soy-free alternative.',
      ),
    ],
    'kecap asin': [
      _SubData(
        sub: 'Kecap Manis Encer + Garam',
        ratio: '1:1 ratio dengan sejumput garam',
        note: 'Memberi rasa asin-manis gurih dengan warna pekat.',
        savings: 15.0,
      ),
      _SubData(
        sub: 'Saus Tiram + Air Garam',
        ratio: '1:1 ratio diencerkan sedikit air',
        note: 'Kaya umami laut untuk tumisan sayur dan daging.',
        savings: 10.0,
      ),
    ],
    'breadcrumbs': [
      _SubData(
        sub: 'Rolled Oats',
        ratio: '1:1 ratio (crushed)',
        note: 'Hearty texture binder for meatballs and burgers.',
        savings: 25.0,
      ),
      _SubData(
        sub: 'Crushed Crackers',
        ratio: '1:1 ratio',
        note: 'Crispy topping for casseroles and coatings.',
        savings: 35.0,
      ),
    ],
    'tepung roti': [
      _SubData(
        sub: 'Rolled Oats (Dihaluskan)',
        ratio: '1:1 ratio',
        note: 'Pengikat adonan bakso atau nugget yang berserat tinggi.',
        savings: 25.0,
      ),
      _SubData(
        sub: 'Kerupuk / Biskuit Tawar Remuk',
        ratio: '1:1 ratio',
        note: 'Lapisan renyah gurih untuk gorengan.',
        savings: 35.0,
      ),
    ],
    'wine': [
      _SubData(
        sub: 'Chicken or Vegetable Broth',
        ratio: '1:1 ratio + 1 tsp Lemon Juice',
        note: 'Non-alcoholic acidic deglazing liquid.',
        savings: 60.0,
      ),
      _SubData(
        sub: 'Apple Cider Vinegar + Water',
        ratio: '1/2 cup Water + 1 tbsp Vinegar',
        note: 'Tangy fruitiness for pan sauces.',
        savings: 50.0,
      ),
    ],
    'egg': [
      _SubData(
        sub: 'Tahu Sutra Halus (Silken Tofu)',
        ratio: '1/4 cup blended tofu per egg',
        note: 'Moisture binder in baked goods and savory patties.',
        savings: 30.0,
      ),
      _SubData(
        sub: 'Flax Egg (Flaxseed + Water)',
        ratio: '1 tbsp Ground Flax + 3 tbsp Water per egg',
        note: 'Let sit 5 mins until gelatinous. Vegan baking binder.',
        savings: 20.0,
      ),
      _SubData(
        sub: 'Mashed Banana',
        ratio: '1/4 cup Mashed Banana per egg',
        note: 'Moist texture binder for sweet baking.',
        savings: 25.0,
      ),
    ],
    'telur': [
      _SubData(
        sub: 'Tahu Sutra Halus (Silken Tofu)',
        ratio: '1/4 cangkir tahu halus per butir telur',
        note: 'Pengikat kelembapan adonan bakwan, perkedel, atau nugget.',
        savings: 30.0,
      ),
      _SubData(
        sub: 'Tepung Maizena + Air',
        ratio: '1 sdm maizena + 2 sdm air per telur',
        note: 'Pengental dan perekat gorengan yang ekonomis.',
        savings: 50.0,
      ),
    ],
    'parmesan': [
      _SubData(
        sub: 'Keju Cheddar Tua Parut',
        ratio: '1:1 ratio',
        note: 'Salty aged cheese substitute readily available at lower cost.',
        savings: 45.0,
      ),
    ],
    'minyak zaitun': [
      _SubData(
        sub: 'Minyak Kelapa Sawit (Palm Cooking Oil)',
        ratio: '1:1 ratio',
        note: 'Minyak goreng standar titik asap tinggi untuk menumis.',
        savings: 60.0,
      ),
    ],
  };

  /// Fetches community-verified substitutions from Firestore (`ingredient_substitutions`),
  /// falling back to local cache or culinary baseline when offline.
  Future<List<IngredientSubstitution>> fetchCommunitySubstitutions(
    String targetIngredient,
    List<PantryLine> pantryLines, {
    bool forceServer = false,
  }) async {
    final cleanTarget = targetIngredient.trim().toLowerCase();
    if (cleanTarget.isEmpty) return const [];

    final communityList = <IngredientSubstitution>[];
    final db = _firestore ?? FirebaseFirestore.instance;

    try {
      QuerySnapshot<Map<String, dynamic>> snapshot;
      final query = db
          .collection('ingredient_substitutions')
          .where('targetIngredient', isEqualTo: cleanTarget);

      try {
        snapshot = await query.get(
          GetOptions(
            source: forceServer ? Source.server : Source.serverAndCache,
          ),
        );
      } catch (_) {
        snapshot = await query.get(const GetOptions(source: Source.cache));
      }

      for (final doc in snapshot.docs) {
        communityList.add(
          IngredientSubstitution.fromMap(
            doc.data(),
            fallbackTarget: targetIngredient,
          ),
        );
      }
    } catch (e) {
      developer.log('Failed to fetch community substitutions from Firestore: $e');
    }

    return getSubstitutions(
      targetIngredient,
      pantryLines,
      communitySubstitutions: communityList,
    );
  }

  /// Records user acceptance telemetry when an ingredient substitution is used in a recipe.
  Future<void> recordSubstitutionAccepted({
    required String targetIngredient,
    required String substitutedName,
    String? userId,
  }) async {
    final db = _firestore ?? FirebaseFirestore.instance;
    try {
      await db.collection('substitution_telemetry').add({
        'targetIngredient': targetIngredient.trim().toLowerCase(),
        'substitutedName': substitutedName.trim(),
        'userId': userId,
        'action': 'accepted',
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      developer.log('Failed to log substitution telemetry: $e');
    }
  }

  /// Records community upvote or downvote for a specific substitution.
  Future<void> recordCommunityVote({
    required String targetIngredient,
    required String substitutedName,
    required bool isUpvote,
  }) async {
    final db = _firestore ?? FirebaseFirestore.instance;
    try {
      final docId = '${targetIngredient.trim().toLowerCase()}_${substitutedName.trim().toLowerCase()}'
          .replaceAll(RegExp(r'[^a-z0-9_]'), '_');
      await db.collection('ingredient_substitutions').doc(docId).set(
        {
          'targetIngredient': targetIngredient.trim().toLowerCase(),
          'substitutedName': substitutedName.trim(),
          'communityUpvotes': FieldValue.increment(isUpvote ? 1 : -1),
          'lastVotedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      developer.log('Failed to record community vote: $e');
    }
  }

  List<IngredientSubstitution> getSubstitutions(
    String targetIngredient,
    List<PantryLine> pantryLines, {
    List<IngredientSubstitution>? communitySubstitutions,
  }) {
    final cleanTarget = targetIngredient.trim().toLowerCase();
    if (cleanTarget.isEmpty) return const [];

    // Check dictionary
    List<_SubData> dictMatches = [];
    for (final entry in _culinaryDictionary.entries) {
      if (cleanTarget.contains(entry.key) || entry.key.contains(cleanTarget)) {
        dictMatches = entry.value;
        break;
      }
    }

    if (dictMatches.isEmpty) {
      // Default fallback
      dictMatches = [
        const _SubData(
          sub: 'Generic Pantry Staple Swap',
          ratio: '1:1 ratio according to taste',
          note: 'Adjust seasoning to match original flavor profile.',
        ),
      ];
    }

    final pantryNames = pantryLines
        .map((l) => l.displayName.trim().toLowerCase())
        .toSet();

    final results = <IngredientSubstitution>[];
    final seenSubNames = <String>{};

    // 1. Add community substitutions first
    if (communitySubstitutions != null && communitySubstitutions.isNotEmpty) {
      for (final comm in communitySubstitutions) {
        final isAvailable = pantryNames.any(
          (name) =>
              comm.substitutedName.toLowerCase().contains(name) ||
              name.contains(comm.substitutedName.toLowerCase().split(' ').first),
        );
        seenSubNames.add(comm.substitutedName.toLowerCase());
        results.add(comm.copyWith(isAvailableInPantry: isAvailable));
      }
    }

    // 2. Add culinary baseline substitutions
    for (final match in dictMatches) {
      final subName = match.sub;
      if (seenSubNames.contains(subName.toLowerCase())) continue;

      final ratio = match.ratio;
      final note = match.note;

      final isAvailable = pantryNames.any(
        (name) =>
            subName.toLowerCase().contains(name) ||
            name.contains(subName.toLowerCase().split(' ').first),
      );

      results.add(
        IngredientSubstitution(
          targetIngredient: targetIngredient,
          substitutedName: subName,
          ratio: ratio,
          culinaryNote: note,
          isAvailableInPantry: isAvailable,
          estimatedSavingsPercent: match.savings,
        ),
      );
    }

    // Sort: 1) pantry available first, 2) community upvotes, 3) descending by estimated savings
    results.sort((a, b) {
      if (a.isAvailableInPantry != b.isAvailableInPantry) {
        return a.isAvailableInPantry ? -1 : 1;
      }
      if (a.communityUpvotes != b.communityUpvotes) {
        return b.communityUpvotes.compareTo(a.communityUpvotes);
      }
      final aSavings = a.estimatedSavingsPercent ?? 0.0;
      final bSavings = b.estimatedSavingsPercent ?? 0.0;
      return bSavings.compareTo(aSavings);
    });

    return results;
  }

  List<IngredientSubstitution> getCostOptimizedSubstitutions(
    String targetIngredient,
    List<PantryLine> pantryLines,
  ) {
    final subs = getSubstitutions(targetIngredient, pantryLines);
    return subs
        .where(
          (s) =>
              s.estimatedSavingsPercent != null &&
              s.estimatedSavingsPercent! > 0,
        )
        .toList();
  }
}
