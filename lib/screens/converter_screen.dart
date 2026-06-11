import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/currencies.dart';
import '../services/exchange_repository.dart';

class ConverterScreen extends StatefulWidget {
  const ConverterScreen({super.key, required this.repository});

  final ExchangeRepository repository;

  @override
  State<ConverterScreen> createState() => _ConverterScreenState();
}

class _ConverterScreenState extends State<ConverterScreen> {
  final _controller = TextEditingController(text: '100');
  String _from = 'TRY';
  String _to = 'USD';

  static final _codes = ['TRY', ...currencyNames.keys];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _swap() {
    setState(() {
      final tmp = _from;
      _from = _to;
      _to = tmp;
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repository;
    final amount = double.tryParse(_controller.text.replaceAll(',', '.')) ?? 0;
    final hasRates = repo.rates.isNotEmpty;
    final result =
        hasRates ? repo.convert(amount: amount, from: _from, to: _to) : null;
    final formatter = NumberFormat('#,##0.00', 'tr_TR');

    return Scaffold(
      appBar: AppBar(title: const Text('Çevirici')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Miktar',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _currencyDropdown(_from, (v) {
                    setState(() => _from = v!);
                  }),
                ),
                IconButton(
                  onPressed: _swap,
                  icon: const Icon(Icons.swap_horiz),
                  tooltip: 'Yön değiştir',
                ),
                Expanded(
                  child: _currencyDropdown(_to, (v) {
                    setState(() => _to = v!);
                  }),
                ),
              ],
            ),
            const SizedBox(height: 32),
            if (!hasRates)
              const Text('Kurlar henüz yüklenmedi.\nÖnce Kurlar sayfasını aç.')
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Text(
                        '${formatter.format(amount)} $_from =',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${formatter.format(result)} $_to',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _currencyDropdown(String value, ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: const InputDecoration(border: OutlineInputBorder()),
      items: [
        for (final code in _codes)
          DropdownMenuItem(
            value: code,
            child: Text('${currencyFlags[code]} $code'),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
