import 'package:flutter/material.dart';
import 'package:cmsc23/test_data/dummy_items.dart';
import 'package:cmsc23/screens/post_widget.dart';

class MainFeed extends StatefulWidget {
  const MainFeed({super.key});

  @override
  State<MainFeed> createState() => _MainFeedState();
}

class _MainFeedState extends State<MainFeed> {
  @override
  void dispose() {
    // _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView.builder(
        itemCount: dummyItems.length,
        itemBuilder: (context, idx) => PostWidget(item: dummyItems[idx]),
      ),
    );
  }
}
