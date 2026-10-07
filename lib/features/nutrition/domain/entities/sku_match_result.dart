import 'package:equatable/equatable.dart';
import 'product_sku.dart';

/// The degree of certainty for a matched receipt or barcode item.
enum SkuMatchConfidence {
  /// Deterministic hit: the raw line matches an already confirmed POS alias for this chain.
  exactAlias,

  /// High-confidence fuzzy or brand match against canonical SKU.
  highFuzzy,

  /// Model-suggested match: recognizable brand or ingredient, but brand-new POS abbreviation.
  suggestedDraft,

  /// Unrecognized line item requiring manual ingredient assignment.
  unknown,
}

/// Represents the evaluation and candidate match for a scanned line item or barcode.
class SkuMatchResult extends Equatable {
  const SkuMatchResult({
    required this.rawLine,
    required this.storeChain,
    required this.confidenceType,
    required this.confidenceScore,
    this.matchedSku,
    this.suggestedIngredientId,
    this.observedPrice,
    this.isNewStoreAlias = false,
  });

  /// Factory for a deterministic hit in the store POS alias index.
  factory SkuMatchResult.exactHit({
    required String rawLine,
    required String storeChain,
    required ProductSku sku,
    double? observedPrice,
  }) {
    return SkuMatchResult(
      rawLine: rawLine,
      storeChain: storeChain,
      confidenceType: SkuMatchConfidence.exactAlias,
      confidenceScore: 1.0,
      matchedSku: sku,
      suggestedIngredientId: sku.ingredientId,
      observedPrice: observedPrice,
      isNewStoreAlias: false,
    );
  }

  /// Factory for a candidate match that should be presented to the user for assisted verification.
  factory SkuMatchResult.proposal({
    required String rawLine,
    required String storeChain,
    required ProductSku candidateSku,
    required double confidenceScore,
    double? observedPrice,
  }) {
    return SkuMatchResult(
      rawLine: rawLine,
      storeChain: storeChain,
      confidenceType: confidenceScore >= 0.8
          ? SkuMatchConfidence.highFuzzy
          : SkuMatchConfidence.suggestedDraft,
      confidenceScore: confidenceScore,
      matchedSku: candidateSku,
      suggestedIngredientId: candidateSku.ingredientId,
      observedPrice: observedPrice,
      isNewStoreAlias: true,
    );
  }

  /// Factory for an item that could not be mapped to any known SKU.
  factory SkuMatchResult.unrecognized({
    required String rawLine,
    required String storeChain,
    String? fallbackIngredientId,
    double? observedPrice,
  }) {
    return SkuMatchResult(
      rawLine: rawLine,
      storeChain: storeChain,
      confidenceType: SkuMatchConfidence.unknown,
      confidenceScore: 0.0,
      matchedSku: null,
      suggestedIngredientId: fallbackIngredientId,
      observedPrice: observedPrice,
      isNewStoreAlias: false,
    );
  }

  final String rawLine;
  final String storeChain;
  final SkuMatchConfidence confidenceType;
  final double confidenceScore;
  final ProductSku? matchedSku;
  final String? suggestedIngredientId;
  final double? observedPrice;
  final bool isNewStoreAlias;

  /// True if the item is an unconfirmed POS format that benefits from Option B verification.
  bool get needsUserVerification =>
      isNewStoreAlias || confidenceType == SkuMatchConfidence.unknown;

  @override
  List<Object?> get props => [
        rawLine,
        storeChain,
        confidenceType,
        confidenceScore,
        matchedSku,
        suggestedIngredientId,
        observedPrice,
        isNewStoreAlias,
      ];
}
