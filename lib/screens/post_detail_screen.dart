import 'package:flutter/material.dart';

import '../app_navigator.dart';
import '../models/post.dart';
import '../services/firebase_service.dart';
import '../services/post_service.dart';
import '../services/role_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_paths.dart';
import '../utils/post_links.dart';
import '../utils/responsive_utils.dart';
import '../widgets/activity_card.dart';
import '../widgets/post_background_canvas.dart';
import '../widgets/post_image_collage.dart';
import '../widgets/post_image_lightbox.dart';
import '../widgets/post_markdown.dart';
import '../widgets/post_poll_card.dart';
import 'comments_screen.dart';

class PostDetailPage extends Page<void> {
  const PostDetailPage({required super.key, required this.postId});

  final String postId;

  @override
  Route<void> createRoute(BuildContext context) {
    return PageRouteBuilder<void>(
      settings: this,
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.black54,
      pageBuilder: (context, animation, secondaryAnimation) {
        return PostDetailScreen(postId: postId);
      },
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }
}

class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({super.key, required this.postId});

  final String postId;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  Post? _post;
  bool _loading = true;
  bool _isAdmin = false;
  bool _missingReported = false;

  String get _uid => FirebaseService.currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(PostDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.postId != widget.postId) {
      _missingReported = false;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final isAdmin = await RoleService.isAdmin();
    final post = await PostService.getPostById(widget.postId);
    if (!mounted) return;
    setState(() {
      _isAdmin = isAdmin;
      _post = post;
      _loading = false;
    });
    if (post == null) {
      _reportMissing();
    }
  }

  void _reportMissing() {
    if (_missingReported) return;
    _missingReported = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This post is no longer available')),
      );
      AppNavigator.go(AppPaths.home);
    });
  }

  void _close() => AppNavigator.go(AppPaths.home);

  Future<void> _share() => PostLinks.copyOrShare(context, widget.postId);

  Future<void> _handleLike() async {
    final post = _post;
    final user = FirebaseService.currentUser;
    if (post == null || user == null) return;
    try {
      await PostService.toggleLike(
        postId: post.id,
        userUid: user.uid,
        userName: user.displayName ?? 'User',
        postAuthorUid: post.authorUid,
        postAuthorName: post.authorName,
      );
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _handleComment() async {
    final post = _post;
    if (post == null) return;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (context) => CommentsScreen(post: post)),
    );
    if (mounted) await _load();
  }

  Future<void> _handleVote(String optionId) async {
    final user = FirebaseService.currentUser;
    if (user == null) return;
    try {
      final next = await PostService.voteOnPoll(
        postId: widget.postId,
        uid: user.uid,
        optionId: optionId,
      );
      if (!mounted) return;
      setState(() => _post = _post?.copyWith(poll: next));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not save vote: $e')));
      }
    }
  }

  Future<void> _handleAddOption(String text) async {
    final post = _post;
    final user = FirebaseService.currentUser;
    if (post == null || user == null) return;
    try {
      final next = await PostService.addPollOption(
        postId: post.id,
        uid: user.uid,
        text: text,
        authorOverride: post.authorUid == user.uid || _isAdmin,
      );
      if (!mounted) return;
      setState(() => _post = post.copyWith(poll: next));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not add option: $e')));
      }
    }
  }

  Future<void> _handleClosePoll() async {
    try {
      final next = await PostService.closePoll(widget.postId);
      if (!mounted) return;
      setState(() => _post = _post?.copyWith(poll: next));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not close poll: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = ResponsiveUtils.isDesktop(context);
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final post = _post;
    if (post == null) {
      return const SizedBox.shrink();
    }

    final body = post.isActivity
        ? ActivityCard(
            post: post,
            currentUserUid: _uid,
            isAdmin: _isAdmin,
            onLike: _handleLike,
            onComment: _handleComment,
          )
        : _PostDetailBody(
            post: post,
            currentUserUid: _uid,
            isAdmin: _isAdmin,
            onClose: _close,
            onShare: _share,
            onLike: _handleLike,
            onComment: _handleComment,
            onVotePoll: _handleVote,
            onAddPollOption: _handleAddOption,
            onClosePoll: _handleClosePoll,
          );

    if (isDesktop) {
      return Center(
        child: Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
            child: body,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.primaryLighter,
      body: SafeArea(child: SizedBox.expand(child: body)),
    );
  }
}

class _PostDetailBody extends StatelessWidget {
  const _PostDetailBody({
    required this.post,
    required this.currentUserUid,
    required this.isAdmin,
    required this.onClose,
    required this.onShare,
    required this.onLike,
    required this.onComment,
    required this.onVotePoll,
    required this.onAddPollOption,
    required this.onClosePoll,
  });

  final Post post;
  final String currentUserUid;
  final bool isAdmin;
  final VoidCallback onClose;
  final VoidCallback onShare;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final ValueChanged<String> onVotePoll;
  final ValueChanged<String> onAddPollOption;
  final VoidCallback onClosePoll;

  @override
  Widget build(BuildContext context) {
    final isLiked = post.isLikedBy(currentUserUid);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundImage: post.authorPhotoUrl != null
                    ? NetworkImage(post.authorPhotoUrl!)
                    : null,
                child: post.authorPhotoUrl == null
                    ? Text(
                        post.authorName[0].toUpperCase(),
                        style: const TextStyle(fontSize: 16),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.authorName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      post.getTimeAgo(),
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Share',
                icon: const Icon(Icons.link),
                onPressed: onShare,
              ),
              IconButton(icon: const Icon(Icons.close), onPressed: onClose),
            ],
          ),
        ),
        const Divider(height: 1),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (post.showsTextBackground)
                  PostBackgroundCanvas(
                    background: post.textBackground!,
                    text: post.text,
                    maxLines: null,
                  )
                else if (post.text.isNotEmpty)
                  PostMarkdown(
                    data: post.text,
                    style: const TextStyle(fontSize: 15),
                  ),
                if (post.displayImageUrls.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  PostImageCollage(
                    images: post.collageImages,
                    layout: post.imageLayout,
                    aspectRatio: 4 / 3,
                    onCellTap: (index) => PostImageLightbox.open(
                      context,
                      urls: post.displayImageUrls,
                      initialIndex: index,
                    ),
                  ),
                ],
                if (post.poll != null) ...[
                  const SizedBox(height: 16),
                  PostPollCard(
                    poll: post.poll!,
                    currentUserUid: currentUserUid,
                    canManage: post.authorUid == currentUserUid || isAdmin,
                    onVote: onVotePoll,
                    onAddOption: onAddPollOption,
                    onClose: (post.authorUid == currentUserUid || isAdmin)
                        ? onClosePoll
                        : null,
                    resolveNames: PostService.displayNamesFor,
                  ),
                ],
                if (post.taggedMembers.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Icon(Icons.person, size: 14, color: Colors.grey[600]),
                      ...post.taggedMembers
                          .map((member) {
                            return Text(
                              member.name,
                              style: TextStyle(
                                fontSize: 13,
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.w500,
                              ),
                            );
                          })
                          .expand(
                            (tagWidget) => [
                              tagWidget,
                              Text(
                                ', ',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          )
                          .toList()
                        ..removeLast(),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              TextButton.icon(
                onPressed: onLike,
                icon: Icon(
                  isLiked ? Icons.favorite : Icons.favorite_border,
                  color: isLiked ? Colors.red : null,
                ),
                label: Text(
                  '${post.likesCount} ${post.likesCount == 1 ? 'Like' : 'Likes'}',
                ),
              ),
              const SizedBox(width: 16),
              TextButton.icon(
                onPressed: onComment,
                icon: const Icon(Icons.mode_comment_outlined),
                label: Text(
                  '${post.commentsCount} ${post.commentsCount == 1 ? 'Comment' : 'Comments'}',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
