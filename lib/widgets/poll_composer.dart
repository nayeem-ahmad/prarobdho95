import 'package:flutter/material.dart';
import '../models/poll.dart';
import 'post_date_time_field.dart';

class PollComposer extends StatelessWidget {
  final List<TextEditingController> optionControllers;
  final bool allowMultiple;
  final bool allowAddOptions;
  final DateTime? closesAt;
  final ValueChanged<bool> onAllowMultiple;
  final ValueChanged<bool> onAllowAddOptions;
  final ValueChanged<DateTime?> onClosesAt;
  final VoidCallback onAddOption;
  final ValueChanged<int> onRemoveOption;
  final VoidCallback? onChanged;

  const PollComposer({
    super.key,
    required this.optionControllers,
    required this.allowMultiple,
    required this.allowAddOptions,
    required this.closesAt,
    required this.onAllowMultiple,
    required this.onAllowAddOptions,
    required this.onClosesAt,
    required this.onAddOption,
    required this.onRemoveOption,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final canAdd = optionControllers.length < Poll.maxOptions;
    final canRemove = optionControllers.length > Poll.minOptions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < optionControllers.length; i++) ...[
          TextField(
            controller: optionControllers[i],
            onChanged: (_) => onChanged?.call(),
            decoration: InputDecoration(
              labelText: 'Option ${i + 1}',
              border: const OutlineInputBorder(),
              suffixIcon: canRemove
                  ? IconButton(
                      tooltip: 'Remove option',
                      icon: const Icon(Icons.close),
                      onPressed: () => onRemoveOption(i),
                    )
                  : null,
            ),
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 8),
        ],
        if (canAdd)
          TextButton.icon(
            onPressed: onAddOption,
            icon: const Icon(Icons.add),
            label: const Text('Add option'),
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Allow multiple answers'),
          value: allowMultiple,
          onChanged: onAllowMultiple,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Allow members to add options'),
          value: allowAddOptions,
          onChanged: onAllowAddOptions,
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => _pickClosesAt(context),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: 'Voting closes (optional)',
              border: const OutlineInputBorder(),
              suffixIcon: closesAt == null
                  ? const Icon(Icons.event)
                  : IconButton(
                      tooltip: 'Clear close time',
                      icon: const Icon(Icons.clear),
                      onPressed: () => onClosesAt(null),
                    ),
            ),
            child: Text(
              closesAt == null
                  ? 'No close time'
                  : PostDateTimeField.formatValue(closesAt!),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pickClosesAt(BuildContext context) async {
    final now = DateTime.now();
    final initial = closesAt ?? now.add(const Duration(days: 7));
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return;
    onClosesAt(PostDateTimeField.combineDateAndTime(date, time));
  }
}
