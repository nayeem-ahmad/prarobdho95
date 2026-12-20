import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/directory_columns.dart';
import 'presence_badge.dart';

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
    this.onMessage,
    this.currentUserId,
    this.sortColumnId = 'id',
    this.sortAscending = true,
    this.columnWidths = const {},
    this.onSort,
    this.onColumnResize,
    this.callingEnabled = true,
    this.messagingEnabled = true,
    this.canEditOthers = false,
    this.onlineIds = const {},
  });

  final List<({String id, Map<String, dynamic> data})> users;
  final Set<String> visibleColumnIds;
  final String? selectedUserId;
  final String? currentUserId;
  final String sortColumnId;
  final bool sortAscending;
  final Map<String, double> columnWidths;
  final ScrollController horizontalController;
  final void Function(String userId, Map<String, dynamic> data) onView;
  final void Function(String userId, Map<String, dynamic> data) onEdit;
  final void Function(String userId, Map<String, dynamic> data) onVoiceCall;
  final void Function(String userId, Map<String, dynamic> data) onVideoCall;
  final void Function(String userId, Map<String, dynamic> data)? onMessage;
  final ValueChanged<String>? onSort;
  final void Function(String id, double width)? onColumnResize;
  final bool callingEnabled;
  final bool messagingEnabled;
  final bool canEditOthers;
  final Set<String> onlineIds;

  static const double actionWidth = 220;

  @override
  Widget build(BuildContext context) {
    final columns = DirectoryColumns.visible(visibleColumnIds);
    const headerStyle = TextStyle(fontWeight: FontWeight.bold);

    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = DirectoryColumns.layoutWidths(
          columns: columns,
          stored: columnWidths,
          viewportWidth: constraints.maxWidth,
          actionWidth: actionWidth,
        );
        final dataContentWidth =
            layout.values.fold<double>(0, (total, width) => total + width) + 32;
        final dataPaneWidth = math.max(0.0, constraints.maxWidth - actionWidth);
        final dataWidth = math.max(dataPaneWidth, dataContentWidth);
        final needsHScroll = dataWidth > dataPaneWidth + 0.5;

        return ClipRect(
          child: Column(
            children: [
              Container(
                color: Colors.grey.shade100,
                child: Row(
                  children: [
                    Expanded(
                      child: Scrollbar(
                        controller: horizontalController,
                        thumbVisibility: needsHScroll,
                        notificationPredicate: (notification) =>
                            notification.metrics.axis == Axis.horizontal,
                        child: SingleChildScrollView(
                          controller: horizontalController,
                          scrollDirection: Axis.horizontal,
                          child: SizedBox(
                            width: dataWidth,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 16,
                              ),
                              child: Row(
                                children: [
                                  for (final column in columns)
                                    SizedBox(
                                      key: Key('directory-col-${column.id}'),
                                      width: layout[column.id],
                                      child: Stack(
                                        children: [
                                          InkWell(
                                            onTap: onSort == null
                                                ? null
                                                : () => onSort!(column.id),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    column.label,
                                                    style: headerStyle,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                if (sortColumnId ==
                                                    column.id) ...[
                                                  const SizedBox(width: 4),
                                                  Icon(
                                                    sortAscending
                                                        ? Icons.arrow_upward
                                                        : Icons.arrow_downward,
                                                    size: 14,
                                                  ),
                                                  const SizedBox(width: 8),
                                                ],
                                              ],
                                            ),
                                          ),
                                          Positioned(
                                            right: 0,
                                            top: 0,
                                            bottom: 0,
                                            child: MouseRegion(
                                              cursor: SystemMouseCursors
                                                  .resizeColumn,
                                              child: GestureDetector(
                                                key: Key(
                                                  'directory-resize-${column.id}',
                                                ),
                                                behavior:
                                                    HitTestBehavior.translucent,
                                                onHorizontalDragUpdate:
                                                    onColumnResize == null
                                                    ? null
                                                    : (details) {
                                                        final current = math.max(
                                                          column.minWidth,
                                                          columnWidths[column
                                                                  .id] ??
                                                              layout[column
                                                                  .id] ??
                                                              column.minWidth,
                                                        );
                                                        onColumnResize!(
                                                          column.id,
                                                          math.max(
                                                            column.minWidth,
                                                            current +
                                                                details
                                                                    .delta
                                                                    .dx,
                                                          ),
                                                        );
                                                      },
                                                child: const SizedBox(width: 8),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(color: Colors.grey.shade200),
                        ),
                      ),
                      child: const SizedBox(
                        width: actionWidth,
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            'Actions',
                            style: headerStyle,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemExtent: 52,
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index];
                    final isSelected = user.id == selectedUserId;
                    final rowColor = isSelected
                        ? Colors.blue.shade50
                        : (index.isEven ? Colors.white : Colors.grey.shade50);

                    return ColoredBox(
                      color: rowColor,
                      child: Row(
                        children: [
                          SizedBox(
                            width: dataPaneWidth,
                            child: _SyncedHPane(
                              controller: horizontalController,
                              contentWidth: dataWidth,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                  horizontal: 16,
                                ),
                                child: Row(
                                  children: [
                                    for (final column in columns)
                                      SizedBox(
                                        width: layout[column.id],
                                        child: column.id == 'id'
                                            ? _DirectoryIdCell(
                                                data: user.data,
                                                online: onlineIds.contains(
                                                  DirectoryColumns.callTargetId(
                                                    user.id,
                                                    user.data,
                                                  ),
                                                ),
                                              )
                                            : Text(
                                                DirectoryColumns.valueFor(
                                                  column.id,
                                                  user.data,
                                                ),
                                                style: column.id == 'name'
                                                    ? const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      )
                                                    : null,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border(
                                left: BorderSide(color: Colors.grey.shade200),
                              ),
                            ),
                            child: SizedBox(
                              width: actionWidth,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: _buildActionButtons(user.id, user.data),
                              ),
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
        );
      },
    );
  }

  Widget _buildActionButtons(String userId, Map<String, dynamic> data) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (!DirectoryColumns.isSelf(userId, data, currentUserId)) ...[
          if (callingEnabled) ...[
            _DirectoryActionButton(
              icon: Icons.call,
              color: const Color(0xFF15803D),
              tooltip: 'Voice Call',
              onPressed: () => onVoiceCall(userId, data),
            ),
            _DirectoryActionButton(
              icon: Icons.videocam,
              color: AppTheme.primaryColor,
              tooltip: 'Video Call',
              onPressed: () => onVideoCall(userId, data),
            ),
          ],
          if (messagingEnabled && onMessage != null)
            _DirectoryActionButton(
              icon: Icons.chat_bubble_outline,
              color: AppTheme.primaryColor,
              tooltip: 'Message',
              onPressed: () => onMessage!(userId, data),
            ),
        ],
        _DirectoryActionButton(
          icon: Icons.visibility,
          color: Colors.blue.shade600,
          tooltip: 'View details',
          onPressed: () => onView(userId, data),
        ),
        if (DirectoryColumns.canEditRow(
          userId: userId,
          currentUserId: currentUserId,
          canEditOthers: canEditOthers,
        ))
          _DirectoryActionButton(
            icon: Icons.edit,
            color: Colors.green.shade600,
            tooltip: 'Edit member',
            onPressed: () => onEdit(userId, data),
          ),
      ],
    );
  }
}

class _SyncedHPane extends StatelessWidget {
  const _SyncedHPane({
    required this.controller,
    required this.contentWidth,
    required this.child,
  });

  final ScrollController controller;
  final double contentWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragUpdate: (details) {
        if (!controller.hasClients) return;
        final position = controller.position;
        if (!position.hasPixels || !position.hasContentDimensions) return;
        final next = (controller.offset - details.delta.dx).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        );
        controller.jumpTo(next);
      },
      child: ClipRect(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final offset = controller.hasClients ? controller.offset : 0.0;
            return OverflowBox(
              alignment: Alignment.centerLeft,
              minWidth: contentWidth,
              maxWidth: contentWidth,
              child: Transform.translate(
                offset: Offset(-offset, 0),
                child: child,
              ),
            );
          },
        ),
      ),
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
            border: hiddenCount > 0
                ? Border.all(color: Colors.blue.shade300)
                : null,
          ),
          child: IconButton(
            icon: Badge(
              isLabelVisible: hiddenCount > 0,
              child: Icon(
                Icons.view_column_outlined,
                size: 22,
                color: hiddenCount > 0
                    ? Colors.blue.shade700
                    : Colors.grey.shade700,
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
  const _DirectoryIdCell({
    required this.data,
    required this.online,
  });

  final Map<String, dynamic> data;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final photoUrl = DirectoryColumns.photoUrl(data);
    return Row(
      children: [
        PresenceBadge(
          online: online,
          child: CircleAvatar(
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
