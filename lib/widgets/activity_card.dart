import 'package:flutter/material.dart';

import '../models/post.dart';
import '../theme/app_theme.dart';
import '../utils/post_links.dart';
import '../utils/responsive_utils.dart';

class ActivityCard extends StatelessWidget {
  final Post post;
  final String currentUserUid;
  final bool isAdmin;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback? onHide;
  final VoidCallback? onDelete;
  final ValueChanged<String>? onOpenMember;

  const ActivityCard({
    super.key,
    required this.post,
    required this.currentUserUid,
    required this.isAdmin,
    required this.onLike,
    required this.onComment,
    this.onHide,
    this.onDelete,
    this.onOpenMember,
  });

  bool get _isJoined => post.activityType == 'joined';

  @override
  Widget build(BuildContext context) {
    final liked = post.isLikedBy(currentUserUid);
    final desktop = ResponsiveUtils.isDesktop(context);
    return Card(
      key: const Key('activity-card'),
      elevation: 2,
      margin: desktop
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 12,
                  backgroundColor: AppTheme.primaryLight,
                  child: Icon(
                    Icons.auto_awesome,
                    size: 14,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Activity',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  post.getTimeAgo(),
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                const Spacer(),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, size: 18),
                  onSelected: (value) {
                    if (value == 'share') {
                      PostLinks.copyOrShare(context, post.id);
                    } else if (value == 'hide') {
                      onHide?.call();
                    } else if (value == 'delete') {
                      onDelete?.call();
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'share',
                      child: Text('Share'),
                    ),
                    if (isAdmin)
                      const PopupMenuItem(
                        value: 'hide',
                        child: Text('Hide'),
                      ),
                    if (isAdmin)
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete'),
                      ),
                  ],
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8, bottom: 4),
              child: Text(
                post.text,
                style: const TextStyle(fontSize: 14, height: 1.35),
              ),
            ),
            if (post.taggedMembers.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final member in post.taggedMembers)
                      InkWell(
                        onTap: () => onOpenMember?.call(member.uid),
                        child: Text(
                          member.name,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            Row(
              children: [
                InkWell(
                  key: Key(_isJoined ? 'activity-say-hi' : 'activity-like'),
                  onTap: onLike,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          liked
                              ? Icons.favorite
                              : (_isJoined
                                  ? Icons.waving_hand_outlined
                                  : Icons.favorite_border),
                          size: 18,
                          color: liked ? Colors.red : Colors.grey[700],
                        ),
                        if (_isJoined) ...[
                          const SizedBox(width: 6),
                          Text(
                            'Say hi',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[800],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (post.likesCount > 0) ...[
                          const SizedBox(width: 4),
                          Text(
                            '${post.likesCount}',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  key: const Key('activity-comment'),
                  onTap: onComment,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.mode_comment_outlined,
                          size: 18,
                          color: Colors.grey[700],
                        ),
                        if (post.commentsCount > 0) ...[
                          const SizedBox(width: 4),
                          Text(
                            '${post.commentsCount}',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
