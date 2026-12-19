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
    final nowYear = DateTime.now().year;
    for (final child in family.children) {
      final line = child.displayLine(nowYear: nowYear);
      if (line.isEmpty) continue;
      children.add(_readRow(Icons.child_care_outlined, line));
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

  void _replaceChild(int index, FamilyChild child) {
    final next = [...family.children];
    next[index] = child;
    onChanged(family.copyWith(children: next));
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
    for (var i = 0; i < family.children.length; i++) {
      final child = family.children[i];
      fields.add(const SizedBox(height: 12));
      fields.add(
        TextFormField(
          key: Key('family-child-$i'),
          initialValue: child.name,
          enabled: enabled,
          onChanged: (value) => _replaceChild(i, child.copyWith(name: value)),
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
                final next = [...family.children]..removeAt(i);
                onChanged(family.copyWith(children: next));
              },
            ),
          ),
        ),
      );
      fields.add(const SizedBox(height: 8));
      fields.add(
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                key: Key('family-child-gender-$i'),
                initialValue: FamilyChild.genders.contains(child.gender)
                    ? child.gender
                    : '',
                items: const [
                  DropdownMenuItem(value: '', child: Text('—')),
                  DropdownMenuItem(value: 'son', child: Text('Son')),
                  DropdownMenuItem(value: 'daughter', child: Text('Daughter')),
                ],
                onChanged: _canEdit
                    ? (value) =>
                          _replaceChild(i, child.copyWith(gender: value ?? ''))
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Gender',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextFormField(
                key: Key('family-child-year-$i'),
                initialValue: child.birthYear?.toString() ?? '',
                enabled: enabled,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                onChanged: (value) {
                  if (value.trim().isEmpty) {
                    _replaceChild(i, child.copyWith(clearBirthYear: true));
                    return;
                  }
                  final year = FamilyChild.sanitizeBirthYear(value);
                  if (year != null) {
                    _replaceChild(i, child.copyWith(birthYear: year));
                  }
                },
                decoration: const InputDecoration(
                  labelText: 'Year of birth',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
      );
    }
    if (family.children.length < FamilyInfo.maxChildren) {
      fields.add(const SizedBox(height: 8));
      fields.add(
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('family-add-child'),
            onPressed: () => onChanged(
              family.copyWith(
                children: [...family.children, const FamilyChild()],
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
