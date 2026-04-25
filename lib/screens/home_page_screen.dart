import 'package:flutter/material.dart';
import 'package:cmsc23/test_data/dummy_items.dart';
import 'package:cmsc23/screens/default_app_bar.dart';
import 'package:cmsc23/screens/post_widget.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void dispose() {
    // _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: DefaultAppBar(),
      body: SafeArea(
        child: ListView.builder(
          itemCount: dummyItems.length,
          itemBuilder: (context, idx) => PostWidget(item: dummyItems[idx]),
        ),
      ),
    );
  }
}
