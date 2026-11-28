import 'package:flutter/material.dart';
import 'search_screen.dart';

class SearchMapScreen extends StatelessWidget {
  const SearchMapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SearchScreen(initialArgs: {'openMap': true});
  }
}
