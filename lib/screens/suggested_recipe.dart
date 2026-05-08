import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cmsc23/providers/recipe_provider.dart';

class SuggestedRecipe extends StatefulWidget {
  final String productName;

  const SuggestedRecipe({super.key, required this.productName});

  @override
  State<SuggestedRecipe> createState() => _SuggestedRecipeState();
}

class _SuggestedRecipeState extends State<SuggestedRecipe> {
  bool _isExpanded = false;
  String? _recipeResult;
  bool _isLoading = false;

  Future<void> _fetchRecipe() async {
    setState(() {
      _isLoading = true;
      _isExpanded = true;
    });

    try {
      final result = await context.read<RecipeProvider>().generateRecipe(
        widget.productName,
      );
      setState(() => _recipeResult = result);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to generate recipe: $e')),
        );
        setState(() => _isExpanded = false);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isExpanded) {
      return Center(
        child: TextButton(
          onPressed: _fetchRecipe,
          child: Text(
            'Show suggested recipes',
            style: TextStyle(
              color: Theme.of(context).colorScheme.secondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
    }

    if (_isLoading) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: CircularProgressIndicator(
            color: Theme.of(context).colorScheme.secondary,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
            child: Text(_recipeResult ?? "No recipe found."),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => setState(() => _isExpanded = false),
              child: Text(
                'Hide suggested recipes',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.secondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
