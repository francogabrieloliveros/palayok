import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cmsc23/screens/post_widget.dart';
import 'package:cmsc23/providers/item_provider.dart';
import 'package:cmsc23/models/item_model.dart';

class MainFeed extends StatefulWidget {
  const MainFeed({super.key});

  @override
  State<MainFeed> createState() => _MainFeedState();
}

class _MainFeedState extends State<MainFeed> {
  String _selectedFilter = 'All types';

  final List<String> _filters = [
    'All types',
    'Plant-based',
    'Keto Friendly',
    'Paleo',
    'Dairy-free',
    'Pescatarian',
    'Nut-free',
    'Raw Food',
    'Halal',
    'Kosher',
  ];

  @override
  Widget build(BuildContext context) {
    final itemStream = context.watch<ItemProvider>().itemStream;
    final green = Theme.of(context).colorScheme.tertiary;

    return SafeArea(
      child: Stack(
        children: [
          StreamBuilder<List<ItemModel>>(
            stream: itemStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: Color(0xFF0C5C2E)),
                );
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text('No posts yet.'));
              }

              final items = _selectedFilter == 'All types'
                  ? snapshot.data!
                  : snapshot.data!
                        .where((item) => item.tags.contains(_selectedFilter))
                        .toList();

              if (items.isEmpty) {
                return Center(
                  child: Text(
                    'No posts tagged "$_selectedFilter".',
                    style: const TextStyle(color: Colors.grey),
                  ),
                );
              }

              return ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, idx) => PostWidget(item: items[idx]),
              );
            },
          ),
          Positioned(
            top: 8,
            left: 8,
            child: IconButton(
              icon: Icon(
                Icons.filter_list,
                color: Colors.white,
                shadows: [
                  Shadow(
                    offset: Offset(1.0, 1.0),
                    blurRadius: 3.0,
                    color: Colors.black.withAlpha(100),
                  ),
                ],
              ),
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                  ),
                  builder: (_) => SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                          child: Text(
                            'Filter by tag',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        ..._filters.map(
                          (f) => ListTile(
                            title: Text(f),
                            trailing: _selectedFilter == f
                                ? Icon(Icons.check, color: green)
                                : null,
                            onTap: () {
                              setState(() => _selectedFilter = f);
                              Navigator.pop(context);
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
