import 'package:flutter/material.dart';

import '../widgets/recipe_import_sheet.dart';

class RecipeParserPage extends StatelessWidget {
  const RecipeParserPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: SafeArea(child: RecipeImportSheet()));
  }
}
