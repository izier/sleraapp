/// Firestore `pantry_events.type` wire values (versioned payloads).
abstract final class PantryEventTypes {
  static const itemAddedSmartParse = 'pantry.item_added.smart_parse';
  static const lineConfirmed = 'pantry.line.confirmed_in_stock';
  static const leftoverRecorded = 'pantry.leftover.recorded';
}
