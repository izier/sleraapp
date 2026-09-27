export '../../../lists/presentation/widgets/create_list_dialog.dart';

import 'package:flutter/material.dart';
import '../../../lists/presentation/widgets/create_list_dialog.dart';
import '../../../lists/domain/entities/slera_list_item.dart';

class CreateCollectionDialog extends StatelessWidget {
  const CreateCollectionDialog({super.key, this.initialItem});

  final SleraListItem? initialItem;

  static Future<String?> show(
    BuildContext context, {
    SleraListItem? initialItem,
  }) {
    return CreateListDialog.show(context, initialItem: initialItem);
  }

  @override
  Widget build(BuildContext context) {
    return CreateListDialog(initialItem: initialItem);
  }
}
