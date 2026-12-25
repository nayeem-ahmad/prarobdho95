import 'package:flutter/material.dart';

import '../app_navigator.dart';
import '../theme/app_theme.dart';
import '../utils/app_paths.dart';
import '../utils/home_classmates.dart';

class HomeClassmatesCard extends StatelessWidget {
  final List<Classmate> members;
  final VoidCallback? onSeeAll;
  final ValueChanged<Classmate>? onTap;
  final String? viewerDepartment;
  final bool showAllDepartments;
  final ValueChanged<bool>? onShowAllChanged;

  const HomeClassmatesCard({
    super.key,
    required this.members,
    this.onSeeAll,
    this.onTap,
    this.viewerDepartment,
    this.showAllDepartments = false,
    this.onShowAllChanged,
  });

  @override
  Widget build(BuildContext context) {
    final department = (viewerDepartment ?? '').trim();
    return Card(
      key: const Key('home-classmates'),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 0, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Classmates',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryColor,
                          ),
                    ),
                  ),
                  TextButton(
                    key: const Key('home-classmates-see-all'),
                    onPressed: onSeeAll,
                    child: const Text('See all'),
                  ),
                ],
              ),
            ),
            if (department.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilterChip(
                      key: const Key('home-classmates-my-dept'),
                      label: Text(department),
                      selected: !showAllDepartments,
                      showCheckmark: false,
                      onSelected: (_) => onShowAllChanged?.call(false),
                    ),
                    FilterChip(
                      key: const Key('home-classmates-all-depts'),
                      label: const Text('All departments'),
                      selected: showAllDepartments,
                      showCheckmark: false,
                      onSelected: (_) => onShowAllChanged?.call(true),
                    ),
                  ],
                ),
              ),
            for (final member in members)
              ListTile(
                key: Key('home-classmate-${member.id}'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primaryLight,
                  backgroundImage: member.photoUrl.isNotEmpty
                      ? NetworkImage(member.photoUrl)
                      : null,
                  child: member.photoUrl.isEmpty
                      ? Text(
                          member.displayName[0].toUpperCase(),
                          style: const TextStyle(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : null,
                ),
                title: Text(
                  member.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: member.subtitle.isEmpty
                    ? null
                    : Text(
                        member.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                onTap: () {
                  if (onTap != null) {
                    onTap!(member);
                    return;
                  }
                  AppNavigator.go(AppPaths.member(member.id));
                },
              ),
          ],
        ),
      ),
    );
  }
}
