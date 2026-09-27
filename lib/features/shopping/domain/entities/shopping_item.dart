import '../../../../shared/models/integrated_ingredient.dart';
import '../../../../shared/utils/number_utils.dart';
import 'package:slera/shared/utils/culinary_quantity_terms.dart';

class ShoppingListItem {
  const ShoppingListItem({
    required this.id,
    required this.name,
    required this.quantity,
    this.quantityValue = 0,
    this.quantityUnit = '',
    this.quantityIntent = 'measured',
    this.recipeNeededQuantityValue = 0,
    this.recipeNeededQuantityUnit = '',
    this.recipeNeededQuantityLabel = '',
    required this.category,
    this.storageType = 'Pantry',
    required this.isChecked,
    required this.pantrySynced,
    required this.createdAt,
    this.recipeId,
    this.recipeTitle,
    this.price,
    this.currency = 'IDR',
    this.warning,
    this.ingredientId,
    this.needsMapping = false,
    this.city,
    this.district,
    this.subdistrict,
    this.addedByUserId,
    this.addedByName,
    this.boughtByUserId,
    this.boughtByName,
    this.storeName,
    this.storeType,
    this.receiptId,
  });

  factory ShoppingListItem.fromMap(Map<String, dynamic> data) {
    int parseCreatedAt(dynamic v) {
      return NumberUtils.safeParseInt(v);
    }

    final quantityLabel = data['quantity']?.toString() ?? '';
    final parsedQuantity = IntegratedIngredient.parseQuantity(quantityLabel);

    return ShoppingListItem(
      id: data['id']?.toString() ?? '',
      name: data['name']?.toString() ?? '',
      quantity: quantityLabel,
      quantityValue:
          (data['quantityValue'] as num?)?.toDouble() ??
          parsedQuantity.quantity,
      quantityUnit: data['quantityUnit']?.toString() ?? parsedQuantity.unit,
      quantityIntent:
          data['quantityIntent']?.toString() ??
          quantityIntentFor(parsedQuantity.quantity, parsedQuantity.unit),
      recipeNeededQuantityValue:
          (data['recipeNeededQuantityValue'] as num?)?.toDouble() ?? 0,
      recipeNeededQuantityUnit:
          data['recipeNeededQuantityUnit']?.toString() ?? '',
      recipeNeededQuantityLabel:
          data['recipeNeededQuantityLabel']?.toString() ?? '',
      category: data['category']?.toString() ?? 'Other',
      storageType: data['storageType']?.toString() ?? 'Pantry',
      isChecked: data['isChecked'] == true,
      pantrySynced: data['pantrySynced'] == true,
      createdAt: parseCreatedAt(data['createdAt']),
      recipeId: data['recipeId']?.toString(),
      recipeTitle: data['recipeTitle']?.toString(),
      price: NumberUtils.safeParseDouble(data['price'], defaultValue: 0.0),
      currency: data['currency']?.toString() ?? 'IDR',
      warning: data['warning']?.toString(),
      ingredientId: data['ingredientId']?.toString(),
      needsMapping: data['needsMapping'] == true,
      city: data['city']?.toString(),
      district: data['district']?.toString(),
      subdistrict: data['subdistrict']?.toString(),
      addedByUserId: data['addedByUserId']?.toString(),
      addedByName: data['addedByName']?.toString(),
      boughtByUserId: data['boughtByUserId']?.toString(),
      boughtByName: data['boughtByName']?.toString(),
      storeName: data['storeName']?.toString(),
      storeType: data['storeType']?.toString(),
      receiptId: data['receiptId']?.toString(),
    );
  }

  final String id;
  final String name;
  final String quantity;
  final double quantityValue;
  final String quantityUnit;
  final String quantityIntent;
  final double recipeNeededQuantityValue;
  final String recipeNeededQuantityUnit;
  final String recipeNeededQuantityLabel;
  final String category;
  final String storageType;
  final bool isChecked;
  final bool pantrySynced;
  final int createdAt;
  final String? recipeId;
  final String? recipeTitle;
  final double? price;
  final String currency;
  final String? warning;
  final String? ingredientId;
  final bool needsMapping;
  final String? city;
  final String? district;
  final String? subdistrict;
  final String? addedByUserId;
  final String? addedByName;
  final String? boughtByUserId;
  final String? boughtByName;
  final String? storeName;
  final String? storeType;
  final String? receiptId;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'quantity': quantity,
      'quantityValue': quantityValue,
      'quantityUnit': quantityUnit,
      'quantityIntent': quantityIntent,
      'recipeNeededQuantityValue': recipeNeededQuantityValue,
      'recipeNeededQuantityUnit': recipeNeededQuantityUnit,
      'recipeNeededQuantityLabel': recipeNeededQuantityLabel,
      'category': category,
      'storageType': storageType,
      'isChecked': isChecked,
      'pantrySynced': pantrySynced,
      'createdAt': createdAt,
      'recipeId': recipeId,
      'recipeTitle': recipeTitle,
      'price': price,
      'currency': currency,
      'warning': warning,
      'ingredientId': ingredientId,
      'needsMapping': needsMapping,
      'city': city,
      'district': district,
      'subdistrict': subdistrict,
      'addedByUserId': ?addedByUserId,
      'addedByName': ?addedByName,
      'boughtByUserId': ?boughtByUserId,
      'boughtByName': ?boughtByName,
      'storeName': ?storeName,
      'storeType': ?storeType,
      'receiptId': ?receiptId,
    };
  }

  ShoppingListItem copyWith({
    String? id,
    String? name,
    String? quantity,
    double? quantityValue,
    String? quantityUnit,
    String? quantityIntent,
    double? recipeNeededQuantityValue,
    String? recipeNeededQuantityUnit,
    String? recipeNeededQuantityLabel,
    String? category,
    String? storageType,
    bool? isChecked,
    bool? pantrySynced,
    int? createdAt,
    String? recipeId,
    String? recipeTitle,
    double? price,
    String? currency,
    String? warning,
    String? ingredientId,
    bool? needsMapping,
    String? city,
    String? district,
    String? subdistrict,
    String? addedByUserId,
    String? addedByName,
    String? boughtByUserId,
    String? boughtByName,
    String? storeName,
    String? storeType,
    String? receiptId,
  }) {
    return ShoppingListItem(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      quantityValue: quantityValue ?? this.quantityValue,
      quantityUnit: quantityUnit ?? this.quantityUnit,
      quantityIntent: quantityIntent ?? this.quantityIntent,
      recipeNeededQuantityValue:
          recipeNeededQuantityValue ?? this.recipeNeededQuantityValue,
      recipeNeededQuantityUnit:
          recipeNeededQuantityUnit ?? this.recipeNeededQuantityUnit,
      recipeNeededQuantityLabel:
          recipeNeededQuantityLabel ?? this.recipeNeededQuantityLabel,
      category: category ?? this.category,
      storageType: storageType ?? this.storageType,
      isChecked: isChecked ?? this.isChecked,
      pantrySynced: pantrySynced ?? this.pantrySynced,
      createdAt: createdAt ?? this.createdAt,
      recipeId: recipeId ?? this.recipeId,
      recipeTitle: recipeTitle ?? this.recipeTitle,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      warning: warning ?? this.warning,
      ingredientId: ingredientId ?? this.ingredientId,
      needsMapping: needsMapping ?? this.needsMapping,
      city: city ?? this.city,
      district: district ?? this.district,
      subdistrict: subdistrict ?? this.subdistrict,
      addedByUserId: addedByUserId ?? this.addedByUserId,
      addedByName: addedByName ?? this.addedByName,
      boughtByUserId: boughtByUserId ?? this.boughtByUserId,
      boughtByName: boughtByName ?? this.boughtByName,
      storeName: storeName ?? this.storeName,
      storeType: storeType ?? this.storeType,
      receiptId: receiptId ?? this.receiptId,
    );
  }
}

String quantityIntentFor(double quantity, String unit) {
  if (CulinaryQuantityTerms.isAsNeededUnit(unit)) return 'as_needed';
  if (quantity > 0) return 'measured';
  return 'unspecified';
}
