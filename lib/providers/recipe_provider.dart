import 'package:flutter/material.dart';
import 'package:flutter_gemini/flutter_gemini.dart';

class RecipeProvider with ChangeNotifier {
  final gemini = Gemini.instance;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<String?> generateRecipe(String ingredient) async {
    _isLoading = true;
    notifyListeners();

    try {
      final value = await gemini.prompt(
        parts: [
          Part.text('''
          Generate me a very short and simple recipe that uses the ingredient $ingredient.
          - MAKE SURE THE RECIPE IS SIMPLE EASY TO MAKE AND SHORT 
          - USE CONCISE STRUCTURING OF SENTENCES 
          - MAKE SURE THAT THE RECIPE IS REAL AND ACTUALLY EXISTS
          - DO NOT DEVIATE FROM THIS FORMAT:

          <Recipe Name>  

          Ingredients
          1.
          2.
          3.
          ...

          Procedure
          1.
          2.
          3.
          ...
          '''),
        ],
      );

      _isLoading = false;
      notifyListeners();

      return value?.output;
    } catch (e) {
      _isLoading = false;
      notifyListeners();

      rethrow;
    }
  }
}
