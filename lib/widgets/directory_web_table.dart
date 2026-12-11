import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/directory_columns.dart';

class DirectoryWebTable extends StatelessWidget {
  const DirectoryWebTable({
    super.key,
    required this.users,
    required this.visibleColumnIds,
    required this.selectedUserId,
    required this.horizontalController,
    required this.onView,
    required this.onEdit,
    required this.onVoiceCall,
    required this.onVideoCall,
    this.currentUserId,
  });

  final List<({String id, Map<String, dynamic> data})> users;
  final Set<String> visibleColumnIds;
  final String? selectedUserId;
  final String? currentUserId;
  final ScrollController horizontalController;
  final void Function(String userId, Map<String, dynamic> data) onView;
  final void Function(String userId, Map<String, dynamic> data) onEdit;
  final void Function(String userId, Map<String, dynamic> data) onVoiceCall;
  final void Function(String userId, Map<String, dynamic> data) onVideoCall;

  static const double actionWidth = 176;

  @override
  Widget build(BuildContext context) {
    final columns = DirectoryColumns.visible(visibleColumnIds);
    const headerStyle = TextStyle(fontWeight: FontWeight.bold);

    return LayoutBuilder(
      builder: (context, constraints) {
        final minWidth = columns.fold<double>(
              0,
              (total, column) => total + column.minWidth,
            ) +
            actionWidth +
            32;
        final tableWidth = math.max(constraints.maxWidth, minWidth);

        return Scrollbar(
          controller: horizontalController,
          thumbVisibility: tableWidth > constraints.maxWidth,
          notificationPredicate: (notification) =>
              notification.metrics.axis == Axis.horizontal,
          child: SingleChildScrollView(
            controller: horizontalController,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: tableWidth,
              child: Column(
                children: [
                  Container(
                    color: Colors.grey.shade100,
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    child: Row(
                      children: [
                        for (final column in columns)
                          Expanded(
                            flex: column.flex,
                            child: Text(column.label, style: headerStyle),
                          ),
                        const SizedBox(
                          width: actionWidth,
                          child: Text(
                            'Actions',
                            style: headerStyle,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: users.length,
                      itemBuilder: (context, index) {
                        final user = users[index];
                        final isSelected = user.id == selectedUserId;

                        return Container(
                          color: isSelected
                              ? Colors.blue.shade50
                              : (index.isEven ? Colors.white : Colors.grey.shade50),
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                          child: Row(
                            children: [
                              for (final column in columns)
                                Expanded(
                                  flex: column.flex,
                                  child: column.id == 'id'
                                      ? _DirectoryIdCell(data: user.data)
                                      : Text(
                                          DirectoryColumns.valueFor(
                                            column.id,
                                            user.data,
                                          ),
                                          style: column.id == 'name'
                                              ? const TextStyle(
                                                  fontWeight: FontWeight.w500,
                                                )
                                              : null,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                ),
                              SizedBox(
                                width: actionWidth,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (!DirectoryColumns.isSelf(
                                      user.id,
                                      user.data,
                                      currentUserId,
                                    )) ...[
                                      _DirectoryActionButton(
                                        icon: Icons.call,
                                        color: const Color(0xFF15803D),
                                        tooltip: 'Voice Call',
                                        onPressed: () =>
                                            onVoiceCall(user.id, user.data),
                                      ),
                                      _DirectoryActionButton(
                                        icon: Icons.videocam,
                                        color: AppTheme.primaryColor,
                                        tooltip: 'Video Call',
                                        onPressed: () =>
                                            onVideoCall(user.id, user.data),
                                      ),
                                    ],
                                    _DirectoryActionButton(
                                      icon: Icons.visibility,
                                      color: Colors.blue.shade600,
                                      tooltip: 'View details',
                                      onPressed: () =>
                                          onView(user.id, user.data),
                                    ),
                                    _DirectoryActionButton(
                                      icon: Icons.edit,
                                      color: Colors.green.shade600,
                                      tooltip: 'Edit member',
                                      onPressed: () =>
                                          onEdit(user.id, user.data),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class DirectoryColumnPickerButton extends StatelessWidget {
  const DirectoryColumnPickerButton({
    super.key,
    required this.visibleColumnIds,
    required this.onToggle,
    required this.onShowAll,
  });

  final Set<String> visibleColumnIds;
  final ValueChanged<String> onToggle;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final hiddenCount = DirectoryColumns.all.length - visibleColumnIds.length;
    return MenuAnchor(
      builder: (context, controller, child) {
        return Container(
          decoration: BoxDecoration(
            color: hiddenCount > 0 ? Colors.blue.shade50 : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: hiddenCount > 0 ? Border.all(color: Colors.blue.shade300) : null,
          ),
          child: IconButton(
            icon: Badge(
              isLabelVisible: hiddenCount > 0,
              child: Icon(
                Icons.view_column_outlined,
                size: 22,
                color: hiddenCount > 0 ? Colors.blue.shade700 : Colors.grey.shade700,
              ),
            ),
            tooltip: 'Columns',
            onPressed: () {
              if (controller.isOpen) {
                controller.close();
              } else {
                controller.open();
              }
            },
          ),
        );
      },
      menuChildren: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Text(
            'Visible columns',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          ),
        ),
        ...DirectoryColumns.all.map((column) {
          final checked = visibleColumnIds.contains(column.id);
          return MenuItemButton(
            closeOnActivate: false,
            onPressed: () => onToggle(column.id),
            leadingIcon: Icon(
              checked ? Icons.check_box : Icons.check_box_outline_blank,
              size: 20,
              color: checked ? AppTheme.primaryColor : Colors.grey,
            ),
            child: Text(column.label),
          );
        }),
        if (hiddenCount > 0)
          MenuItemButton(
            closeOnActivate: false,
            onPressed: onShowAll,
            leadingIcon: const Icon(Icons.select_all, size: 20),
            child: const Text('Show all'),
          ),
      ],
    );
  }
}

class _DirectoryIdCell extends StatelessWidget {
  const _DirectoryIdCell({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final photoUrl = DirectoryColumns.photoUrl(data);
    return Row(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: AppTheme.primaryLight,
          backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
          child: photoUrl == null
              ? Text(
                  DirectoryColumns.displayInitial(data),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryColor,
                  ),
                )
              : null,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            DirectoryColumns.valueFor('id', data),
            style: const TextStyle(fontWeight: FontWeight.w600),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _DirectoryActionButton extends StatelessWidget {
  const _DirectoryActionButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 18, color: color),
      onPressed: onPressed,
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        minimumSize: const Size(36, 36),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: EdgeInsets.zero,
      ),
    );
  }
}
