import 'package:flutter/material.dart';

import 'ui/calculator/calculator_page.dart';
import 'ui/chart/chart_page.dart';
import 'ui/data/data_page.dart';
import 'ui/history/history_page.dart';

void main() {
  runApp(const CalcLabApp());
}

class CalcLabApp extends StatelessWidget {
  const CalcLabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CalcLab',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E5CB8),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;

  // 使用 IndexedStack 保持各 Tab 状态，切换 Tab 不重建页面
  final List<Widget> _pages = const [
    CalculatorPage(),
    DataPage(),
    ChartPage(),
    HistoryPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.calculate),
            label: '计算器',
          ),
          NavigationDestination(
            icon: Icon(Icons.cleaning_services),
            label: '数据',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart),
            label: '图表',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: '历史',
          ),
        ],
      ),
    );
  }
}
