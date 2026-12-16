import 'package:flutter/material.dart';

class NewMessageDialog extends StatefulWidget {
  const NewMessageDialog({
    super.key,
    required this.members,
    required this.onPick,
  });

  final List<({String id, String name})> members;
  final ValueChanged<String> onPick;

  @override
  State<NewMessageDialog> createState() => _NewMessageDialogState();
}

class _NewMessageDialogState extends State<NewMessageDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.members
        : widget.members
            .where((m) => m.name.toLowerCase().contains(q))
            .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            key: const Key('new-message-search'),
            decoration: const InputDecoration(
              hintText: 'Search members',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        Expanded(
          child: ListView(
            children: [
              for (final member in filtered)
                ListTile(
                  title: Text(member.name),
                  onTap: () => widget.onPick(member.id),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
