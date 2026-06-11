import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'screens/converter_screen.dart';
import 'screens/history_screen.dart';
import 'screens/rates_screen.dart';
import 'services/exchange_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR');
  runApp(const DovizCebiApp());
}

class DovizCebiApp extends StatelessWidget {
  const DovizCebiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Döviz & Altın Cebi',
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF1B5E20),
        useMaterial3: true,
      ),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _repository = ExchangeRepository();
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      RatesScreen(repository: _repository),
      ConverterScreen(repository: _repository),
      const HistoryScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.currency_lira),
            label: 'Kurlar',
          ),
          NavigationDestination(
            icon: Icon(Icons.swap_horiz),
            label: 'Çevirici',
          ),
          NavigationDestination(
            icon: Icon(Icons.show_chart),
            label: 'Grafik',
          ),
        ],
      ),
    );
  }
}
