import 'package:flutter/material.dart';

import 'comparison_controller.dart';
import 'comparison_screen.dart';
import 'converter_controller.dart';
import 'converter_screen.dart';

class CurrencyApp extends StatelessWidget {
  const CurrencyApp({super.key, required this.converter, required this.week, required this.month});

  final ConverterController converter;
  final ComparisonController week;
  final ComparisonController month;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Курсы НБМ',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: HomeShell(converter: converter, week: week, month: month),
    );
  }
}

/// Bottom navigation between the converter and the two comparison screens.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.converter, required this.week, required this.month});

  final ConverterController converter;
  final ComparisonController week;
  final ComparisonController month;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    // The month is loaded right away, not when its tab is opened: it also covers the week,
    // so both comparison screens have cached data if the network disappears later.
    widget.converter.load().then((_) {
      if (mounted && widget.month.history == null && !widget.month.isLoading) {
        widget.month.load();
      }
    });
  }

  void _select(int index) {
    setState(() => _index = index);
    // History is loaded when a comparison screen is opened for the first time.
    final controller = switch (index) {
      1 => widget.week,
      2 => widget.month,
      _ => null,
    };
    if (controller != null && controller.history == null && !controller.isLoading) {
      controller.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Курсы НБМ')),
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: [
            ConverterScreen(controller: widget.converter),
            ComparisonScreen(controller: widget.week, title: 'Сравнение за неделю'),
            ComparisonScreen(controller: widget.month, title: 'Сравнение за месяц'),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.currency_exchange), label: 'Конвертер'),
          NavigationDestination(icon: Icon(Icons.show_chart), label: 'Неделя'),
          NavigationDestination(icon: Icon(Icons.calendar_month), label: 'Месяц'),
        ],
      ),
    );
  }
}
