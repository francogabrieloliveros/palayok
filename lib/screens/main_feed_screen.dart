import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cmsc23/screens/post_widget.dart';
import 'package:cmsc23/providers/item_provider.dart';
import 'package:cmsc23/models/item_model.dart';

class MainFeed extends StatelessWidget {
  const MainFeed({super.key});

  @override
  Widget build(BuildContext context) {
    final itemStream = context.watch<ItemProvider>().itemStream;

    return SafeArea(
      child: StreamBuilder<List<ItemModel>>(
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

          final items = snapshot.data!;

          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, idx) => PostWidget(item: items[idx]),
          );
        },
      ),
    );
  }
}
