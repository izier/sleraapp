export '../../../lists/presentation/widgets/save_to_list_sheet.dart';

import 'package:flutter/material.dart';
import '../../../lists/presentation/widgets/save_to_list_sheet.dart';
import '../../../lists/domain/entities/slera_list_item.dart';

class SaveToCollectionSheet extends StatelessWidget {
  const SaveToCollectionSheet({
    super.key,
    required this.itemType,
    required this.refId,
    required this.title,
    this.thumbnailUrl,
    this.authorName,
  });

  final SleraListItemType itemType;
  final String refId;
  final String title;
  final String? thumbnailUrl;
  final String? authorName;

  static Future<void> show(
    BuildContext context, {
    required SleraListItemType itemType,
    required String refId,
    required String title,
    String? thumbnailUrl,
    String? authorName,
  }) {
    return SaveToListSheet.show(
      context,
      itemType: itemType,
      refId: refId,
      title: title,
      thumbnailUrl: thumbnailUrl,
      authorName: authorName,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SaveToListSheet(
      itemType: itemType,
      refId: refId,
      title: title,
      thumbnailUrl: thumbnailUrl,
      authorName: authorName,
    );
  }
}
