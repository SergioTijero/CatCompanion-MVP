import '../../core/formatters.dart';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class DateInput extends StatelessWidget {
  const DateInput({
    required this.label,
    required this.value,
    required this.onChanged,
    this.lastDate,
    this.canClear = false,
    super.key,
  });
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?>? onChanged;
  final DateTime? lastDate;
  final bool canClear;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onChanged == null
        ? null
        : () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: value ?? DateTime.now(),
              firstDate: DateTime(1900),
              lastDate: lastDate ?? DateTime(DateTime.now().year + 10, 12, 31),
            );
            if (picked != null && context.mounted) onChanged?.call(picked);
          },
    borderRadius: BorderRadius.circular(12),
    child: Semantics(
      button: true,
      label: label,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          enabled: onChanged != null,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value == null ? 'Seleccionar fecha' : formatDate(value!),
              ),
            ),
            if (canClear && value != null)
              IconButton(
                tooltip: 'Quitar fecha',
                onPressed: onChanged == null
                    ? null
                    : () => onChanged?.call(null),
                icon: const Icon(CupertinoIcons.xmark_circle, size: 20),
              )
            else
              const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(CupertinoIcons.calendar, size: 22),
              ),
          ],
        ),
      ),
    ),
  );
}

class TimeInput extends StatelessWidget {
  const TimeInput({
    required this.label,
    required this.hour,
    required this.minute,
    required this.onChanged,
    super.key,
  });
  final String label;
  final int hour;
  final int minute;
  final ValueChanged<TimeOfDay>? onChanged;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onChanged == null
        ? null
        : () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: TimeOfDay(hour: hour, minute: minute),
            );
            if (picked != null && context.mounted) onChanged?.call(picked);
          },
    borderRadius: BorderRadius.circular(12),
    child: Semantics(
      button: true,
      label: '$label: ${formatTime(hour, minute)}',
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          enabled: onChanged != null,
        ),
        child: Row(
          children: [
            Expanded(child: Text(formatTime(hour, minute))),
            const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(CupertinoIcons.clock, size: 22),
            ),
          ],
        ),
      ),
    ),
  );
}

class FormError extends StatelessWidget {
  const FormError(this.message, {super.key});
  final String? message;
  @override
  Widget build(BuildContext context) => message == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  CupertinoIcons.exclamationmark_circle,
                  color: AppColors.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ),
          ),
        );
}
