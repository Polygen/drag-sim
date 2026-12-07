import 'package:flutter/material.dart';

/// Compact reusable Flutter card displaying audited drag simulation metrics
/// (`0-100 km/h`, `60 ft`, `400 m`, `1/4 mile`, and trap speed).
class DragResultCard extends StatelessWidget {
  const DragResultCard({
    super.key,
    required this.vehicleName,
    required this.result,
  });

  final String vehicleName;
  final Map<String, dynamic> result;

  String _fmt(Object? v, {int decimals = 2, String suffix = ''}) {
    if (v is! num) return '—';
    return '${v.toDouble().toStringAsFixed(decimals)}$suffix';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              vehicleName,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _Metric(label: '0–100', value: _fmt(result['timeTo100'], suffix: ' s')),
                _Metric(label: '60 ft', value: _fmt(result['split_60ft_s'], suffix: ' s')),
                _Metric(label: '400 m', value: _fmt(result['time400m'], suffix: ' s')),
                _Metric(
                  label: '1/4 mi',
                  value: _fmt(result['quarterMileTime'], suffix: ' s'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Trap: ${_fmt(result['quarterMileSpeedKmh'], decimals: 1, suffix: ' km/h')}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 2),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
