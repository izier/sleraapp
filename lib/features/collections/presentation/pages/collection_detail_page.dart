export '../../../lists/presentation/pages/list_detail_page.dart';

import 'package:flutter/material.dart';
import '../../../lists/presentation/pages/list_detail_page.dart';

class CollectionDetailPage extends StatelessWidget {
  const CollectionDetailPage({super.key, required this.collectionId});

  final String collectionId;

  @override
  Widget build(BuildContext context) {
    return ListDetailPage(listId: collectionId);
  }
}
