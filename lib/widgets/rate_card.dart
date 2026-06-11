import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class RateCard extends StatelessWidget {
  const RateCard({
    super.key,
    required this.flag,
    required this.title,
    required this.subtitle,
    required this.tryValue,
    this.onTap,
  });

  final String flag;
  final String title;
  final String subtitle;
  final double? tryValue;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(locale: 'tr_TR', symbol: '₺');
    return Card(
      child: ListTile(
        leading: Text(flag, style: const TextStyle(fontSize: 28)),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Text(
          tryValue == null ? 'Yüklenemedi' : formatter.format(tryValue),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        onTap: onTap,
      ),
    );
  }
}
