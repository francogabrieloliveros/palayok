import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cmsc23/screens/post_widget.dart';
import 'package:cmsc23/providers/auth_provider.dart' as ap;
import 'package:cmsc23/providers/item_provider.dart';
import 'package:cmsc23/models/item_model.dart';

class MainFeed extends StatefulWidget {
  const MainFeed({super.key});

  @override
  State<MainFeed> createState() => _MainFeedState();
}

class _MainFeedState extends State<MainFeed> {
  String _selectedFilter = 'All types';

  // User location & radius for proximity filtering
  double? _userLat;
  double? _userLng;
  int _userRange = 10; // default 10 km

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
  void initState() {
    super.initState();
    _loadUserLocation();
  }

  Future<void> _loadUserLocation() async {
    final authProvider = context.read<ap.AuthProvider>();
    final info = await authProvider.fetchCurrentUserInfo();
    if (info != null && mounted) {
      setState(() {
        _userLat = info['latitude']?.toDouble();
        _userLng = info['longitude']?.toDouble();
        _userRange = info['range']?.toInt() ?? 10;
      });
    }
  }

  /// Returns distance in km between user and an item, or null if location unknown.
  double? _distanceToItem(ItemModel item) {
    if (_userLat == null || _userLng == null) return null;
    if (item.latitude == 0.0 && item.longitude == 0.0) return null;

    final meters = Geolocator.distanceBetween(
      _userLat!,
      _userLng!,
      item.latitude,
      item.longitude,
    );
    return meters / 1000.0; // convert to km
  }

  /// Apply both tag and proximity filters to the item list.
  List<ItemModel> _applyFilters(List<ItemModel> allItems) {
    var items = allItems;

    // Tag filter
    if (_selectedFilter != 'All types') {
      items = items
          .where((item) => item.tags.contains(_selectedFilter))
          .toList();
    }

    // Proximity filter — only if user has a stored location
    if (_userLat != null && _userLng != null) {
      items = items.where((item) {
        final dist = _distanceToItem(item);
        // Keep items with no location data (don't exclude them)
        if (dist == null) return true;
        return dist <= _userRange;
      }).toList();
    }

    return items;
  }

  Future<void> _handleRefresh() async {
    await _loadUserLocation();
    if (mounted) {
      context.read<ItemProvider>().fetchItems();
    }
    // Small delay for UI feedback
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Widget build(BuildContext context) {
    final itemStream = context.watch<ItemProvider>().itemStream;
    final green = Theme.of(context).colorScheme.tertiary;

    return SafeArea(
      child: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _handleRefresh,
            color: Theme.of(context).colorScheme.primary,
            child: StreamBuilder<List<ItemModel>>(
              stream: itemStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.6,
                        child: Center(child: Text('Error: ${snapshot.error}')),
                      ),
                    ],
                  );
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.6,
                        child: const Center(child: Text('No posts yet.')),
                      ),
                    ],
                  );
                }

                final items = _applyFilters(snapshot.data!);

                if (items.isEmpty) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.6,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.location_off_outlined,
                                  size: 48,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _selectedFilter == 'All types'
                                      ? 'No posts within ${_userRange}km of your location.'
                                      : 'No "$_selectedFilter" posts within ${_userRange}km.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }

                return ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: items.length,
                  itemBuilder: (context, idx) => PostWidget(item: items[idx]),
                );
              },
            ),
          ),
          // Filter button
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
              onPressed: () => _showFilterSheet(context, green),
            ),
          ),
          // Radius badge — shows current discovery radius
          if (_userLat != null)
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: () => _showRadiusDialog(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.near_me, color: Colors.white, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        '${_userRange}km',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showFilterSheet(BuildContext context, Color green) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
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
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
  }

  void _showRadiusDialog(BuildContext context) {
    final green = Theme.of(context).colorScheme.secondary;
    int tempRange = _userRange;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Discovery Radius'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${tempRange}km',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: green,
                ),
              ),
              const SizedBox(height: 8),
              Slider(
                value: tempRange.toDouble(),
                min: 1,
                max: 100,
                divisions: 99,
                activeColor: green,
                label: '${tempRange}km',
                onChanged: (v) {
                  setDialogState(() => tempRange = v.round());
                },
              ),
              Text(
                'Show items within this distance',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                setState(() => _userRange = tempRange);
                // Persist to Firestore
                await context.read<ap.AuthProvider>().updateProfile({
                  'range': tempRange,
                });
                if (ctx.mounted) Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(backgroundColor: green),
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }
}
