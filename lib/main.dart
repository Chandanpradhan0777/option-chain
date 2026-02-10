import 'package:flutter/material.dart';
import 'package:option_chain_widget/option_chain_optimized.dart';
import 'package:option_chain_widget/option_chain_page.dart';

void main() {
  runApp(const OptionChainApp());
}

class OptionChainApp extends StatelessWidget {
  const OptionChainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Option Chain Widget',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
        useMaterial3: true,
      ),
      home: const OptionChainPageOptimized(),
    );
  }
}

