import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/family_info.dart';
import '../theme/app_theme.dart';

class FamilyCard extends StatelessWidget {
  const FamilyCard({
    super.key,
    required this.family,
    required this.onChanged,
    this.editing = false,
    this.showVisibility = false,
    this.enabled = true,
  });

  final FamilyInfo family;
  final ValueChanged<FamilyInfo> onChanged;
  final bool editing;
  final bool showVisibility;
  final bool enabled;

  bool get _canEdit => editing && enabled;

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const Key('family-card'),
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.family_restroom, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                Text(
                  'Family',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_canEdit) ..._editFields() else ..._viewFields(),
            if (showVisibility) ...[
              const SizedBox(height: 8),
              SwitchListTile(
                key: const Key('family-visible-to-self'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Show to this member'),
                value: family.visibleToSelf,
                onChanged: _canEdit
                    ? (value) => onChanged(family.copyWith(visibleToSelf: value))
                    : null,
              ),
              SwitchListTile(
                key: const Key('family-visible-to-friends'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Show to classmates'),
                value: family.visibleToFriends,
                onChanged: _canEdit
                    ? (value) =>
                          onChanged(family.copyWith(visibleToFriends: value))
                    : null,
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _viewFields() {
    if (family.isEmpty) {
      return const [Text('No family info recorded')];
    }
    final children = <Widget>[];
    if (family.spouseName.trim().isNotEmpty) {
      children.add(_readRow(Icons.favorite_outline, family.spouseName.trim()));
    }
    for (final name in family.childrenNames) {
      final trimmed = name.trim();
      if (trimmed.isEmpty) continue;
      children.add(_readRow(Icons.child_care_outlined, trimmed));
    }
    return children;
  }

  Widget _readRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppTheme.primaryMedium),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  List<Widget> _editFields() {
    final fields = <Widget>[
      TextFormField(
        key: const Key('family-spouse'),
        initialValue: family.spouseName,
        enabled: enabled,
        onChanged: (value) => onChanged(family.copyWith(spouseName: value)),
        inputFormatters: [
          LengthLimitingTextInputFormatter(FamilyInfo.spouseMaxLength),
        ],
        decoration: const InputDecoration(
          labelText: 'Spouse / partner name',
          prefixIcon: Icon(Icons.favorite_outline),
          border: OutlineInputBorder(),
        ),
      ),
    ];
    for (var i = 0; i < family.childrenNames.length; i++) {
      fields.add(const SizedBox(height: 12));
      fields.add(
        TextFormField(
          key: Key('family-child-$i'),
          initialValue: family.childrenNames[i],
          enabled: enabled,
          onChanged: (value) {
            final next = [...family.childrenNames];
            next[i] = value;
            onChanged(family.copyWith(childrenNames: next));
          },
          inputFormatters: [
            LengthLimitingTextInputFormatter(FamilyInfo.childNameMaxLength),
          ],
          decoration: InputDecoration(
            labelText: 'Child name',
            prefixIcon: const Icon(Icons.child_care_outlined),
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              key: Key('family-remove-child-$i'),
              tooltip: 'Remove child',
              icon: const Icon(Icons.close),
              onPressed: () {
                final next = [...family.childrenNames]..removeAt(i);
                onChanged(family.copyWith(childrenNames: next));
              },
            ),
          ),
        ),
      );
    }
    if (family.childrenNames.length < FamilyInfo.maxChildren) {
      fields.add(const SizedBox(height: 8));
      fields.add(
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('family-add-child'),
            onPressed: () => onChanged(
              family.copyWith(
                childrenNames: [...family.childrenNames, ''],
              ),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Add child'),
          ),
        ),
      );
    }
    return fields;
  }
}
