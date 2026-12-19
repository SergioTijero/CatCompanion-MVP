import '../../core/formatters.dart';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/models/care_record.dart';
import '../../core/theme/app_theme.dart';

IconData careIcon(CareKind kind) => switch (kind) {
  CareKind.weight => CupertinoIcons.chart_bar,
  CareKind.vaccine => CupertinoIcons.bandage,
  CareKind.medication => CupertinoIcons.capsule,
  CareKind.event => CupertinoIcons.calendar,
};

String recordTitle(CareRecord record) => record.kind == CareKind.weight
    ? 'Peso: ${NumberFormat.decimalPattern('es').format(record.weightKg)} kg'
    : record.title;

class RecordTile extends StatelessWidget {
  const RecordTile({required this.record, required this.onTap, super.key});
  final CareRecord record;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: record.kind == CareKind.weight
                        ? AppColors.yellow.withValues(alpha: .3)
                        : AppColors.selection,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    careIcon(record.kind),
                    color: AppColors.purple,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recordTitle(record),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${record.kind.label} · ${formatDate(record.date)}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                CupertinoIcons.chevron_right,
                size: 18,
                color: AppColors.secondary,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
