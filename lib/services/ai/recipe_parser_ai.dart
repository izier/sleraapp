import 'ai_service.dart';

class RecipeParserAI implements AIService {
  @override
  Future<Map<String, dynamic>> process(String input, {String? locale}) async {
    // Simulated AI latency
    await Future.delayed(const Duration(seconds: 2));

    final lines = input.split('\n');
    String title = 'Parsed Recipe';
    final List<Map<String, dynamic>> ingredients = [];
    final List<String> steps = [];
    String description = '';

    bool inIngredients = false;
    bool inSteps = false;

    for (var line in lines) {
      line = line.trim();
      if (line.isEmpty) continue;

      if (line.toLowerCase().startsWith('title:')) {
        title = line.substring(6).trim();
        continue;
      }
      if (line.toLowerCase().startsWith('description:')) {
        description = line.substring(12).trim();
        continue;
      }
      if (line.toLowerCase() == 'ingredients:') {
        inIngredients = true;
        inSteps = false;
        continue;
      }
      if (line.toLowerCase() == 'steps:') {
        inIngredients = false;
        inSteps = true;
        continue;
      }

      if (inIngredients) {
        // Simple parser: "quantity unit name"
        final match = RegExp(r'^([\d\.\/]+)\s*(\w+)?\s+(.+)$').firstMatch(line);
        if (match != null) {
          ingredients.add({
            'quantity': match.group(1),
            'unit': match.group(2) ?? '',
            'name': match.group(3),
          });
        } else {
          ingredients.add({'name': line, 'quantity': '1', 'unit': ''});
        }
      } else if (inSteps) {
        steps.add(line);
      } else if (description.isEmpty && !line.contains(':')) {
        description = line;
      }
    }

    return {
      'title': title,
      'description': description,
      'ingredients': ingredients,
      'steps': steps,
    };
  }
}
