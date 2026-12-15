import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../models/app_settings.dart';
import '../models/post.dart';
import '../services/app_settings_service.dart';
import '../services/post_service.dart';
import '../services/firebase_service.dart';
import '../services/role_service.dart';
import '../theme/app_theme.dart';
import '../utils/home_feed_layout.dart';
import '../widgets/post_poll_card.dart';
import 'comments_screen.dart';
import 'edit_post_screen.dart';
import 'user_detail_screen.dart';

class UpdatesScreen extends StatefulWidget {
  final List<Widget> leadingSlivers;

  const UpdatesScreen({
    super.key,
    this.leadingSlivers = const [],
  });

  @override
  State<UpdatesScreen> createState() => UpdatesScreenState();
}

class UpdatesScreenState extends State<UpdatesScreen> {
  final _currentUser = FirebaseService.currentUser;
  final _scrollController = ScrollController();
  
  final List<Post> _posts = [];
  final List<Post> _scheduledPosts = [];
  bool _isLoading = false;
  bool _hasMore = true;
  bool _isInitialLoad = true;
  bool _isAdmin = false;
  String? _lastPostId;
  
  static const int _pageSize = 10;

  @override
  void initState() {
    super.initState();
    _bootstrap();
    _scrollController.addListener(_onScroll);
  }

  Future<void> _bootstrap() async {
    final isAdmin = await RoleService.isAdmin();
    if (!mounted) return;
    setState(() => _isAdmin = isAdmin);
    await _loadInitialPosts();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMorePosts();
    }
  }

  Future<void> _loadInitialPosts() async {
    if (_isLoading) return;
    
    setState(() {
      _isLoading = true;
      _isInitialLoad = true;
    });

    try {
      final postsFuture = PostService.getPaginatedPosts(limit: _pageSize);
      final scheduledFuture = _isAdmin
          ? PostService.getScheduledPosts()
          : Future.value(<Post>[]);
      final posts = await postsFuture;
      final scheduled = await scheduledFuture;
      
      if (mounted) {
        setState(() {
          _posts
            ..clear()
            ..addAll(posts);
          _scheduledPosts
            ..clear()
            ..addAll(scheduled);
          _hasMore = posts.length >= _pageSize;
          _lastPostId = posts.isNotEmpty ? posts.last.id : null;
          _isLoading = false;
          _isInitialLoad = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isInitialLoad = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading posts: $e')),
        );
      }
    }
  }

  Future<void> _loadMorePosts() async {
    if (_isLoading || !_hasMore || _lastPostId == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final lastDoc = await PostService.getPostDocument(_lastPostId!);
      if (lastDoc == null) {
        setState(() {
          _isLoading = false;
          _hasMore = false;
        });
        return;
      }

      final posts = await PostService.getPaginatedPosts(
        limit: _pageSize,
        lastDocument: lastDoc,
      );

      if (mounted) {
        setState(() {
          _posts.addAll(posts);
          _hasMore = posts.length >= _pageSize;
          _lastPostId = posts.isNotEmpty ? posts.last.id : _lastPostId;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> reload() => _refreshPosts();

  Future<void> _refreshPosts() async {
    _lastPostId = null;
    _hasMore = true;
    await _loadInitialPosts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryLighter,
      body: RefreshIndicator(
        onRefresh: _refreshPosts,
        child: _buildPostsView(context),
      ),
    );
  }

  Widget _buildPostsView(BuildContext context) {
    return StreamBuilder<AppSettings>(
      stream: AppSettingsService.watch(),
      builder: (context, snapshot) {
        return _buildPostsScroll(
          context,
          snapshot.data ?? AppSettings.defaults,
        );
      },
    );
  }

  Widget _buildPostsScroll(BuildContext context, AppSettings settings) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = kIsWeb && screenWidth >= 900;
    final crossAxisCount =
        HomeFeedLayout.feedColumnsForWindow(screenWidth, settings: settings);
    final isEmpty = !_isInitialLoad &&
        _posts.isEmpty &&
        _scheduledPosts.isEmpty;

    return CustomScrollView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        ...widget.leadingSlivers,
        if (_isInitialLoad)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (isEmpty)
          SliverToBoxAdapter(child: _buildEmptyFeed())
        else ...[
          if (_scheduledPosts.isNotEmpty)
            SliverToBoxAdapter(child: _buildScheduledSection()),
          if (isDesktop)
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverToBoxAdapter(
                child: _DesktopMasonry(
                  columns: crossAxisCount,
                  children: [
                    for (final post in _posts)
                      DesktopPostCard(
                        post: post,
                        currentUserUid: _currentUser?.uid ?? '',
                        isAdmin: _isAdmin,
                        onLike: () => _handleLike(post),
                        onComment: () => _handleComment(post),
                        onEdit: () => _handleEdit(post),
                        onDelete: () => _handleDelete(post),
                        onVotePoll: (optionId) =>
                            _handleVotePoll(post, optionId),
                        onAddPollOption: (text) =>
                            _handleAddPollOption(post, text),
                        onClosePoll: () => _handleClosePoll(post),
                      ),
                  ],
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final post = _posts[index];
                  return _PostCard(
                    post: post,
                    currentUserUid: _currentUser?.uid ?? '',
                    isAdmin: _isAdmin,
                    onLike: () => _handleLike(post),
                    onComment: () => _handleComment(post),
                    onEdit: () => _handleEdit(post),
                    onDelete: () => _handleDelete(post),
                    onVotePoll: (optionId) => _handleVotePoll(post, optionId),
                    onAddPollOption: (text) => _handleAddPollOption(post, text),
                    onClosePoll: () => _handleClosePoll(post),
                  );
                },
                childCount: _posts.length,
              ),
            ),
          if (_hasMore)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildEmptyFeed() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 48),
      child: Column(
        children: [
          Icon(Icons.article_outlined, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No updates yet',
            style: TextStyle(
              fontSize: 20,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Be the first to share an update!',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduledSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SCHEDULED',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 8),
          ..._scheduledPosts.map((post) {
            final isOwnPost = post.authorUid == _currentUser?.uid;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(
                  post.authorName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${post.scheduledSubtitle}\n${post.text}',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                isThreeLine: true,
                trailing: _PostOverflowMenu(
                  isOwnPost: isOwnPost,
                  isAdmin: _isAdmin,
                  onEdit: () => _handleEdit(post),
                  onDelete: () => _handleDelete(post),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  void _replacePost(Post post) {
    setState(() {
      final liveIndex = _posts.indexWhere((item) => item.id == post.id);
      if (liveIndex >= 0) {
        _posts[liveIndex] = post;
      }
      final scheduledIndex =
          _scheduledPosts.indexWhere((item) => item.id == post.id);
      if (scheduledIndex >= 0) {
        _scheduledPosts[scheduledIndex] = post;
      }
    });
  }

  Future<void> _handleVotePoll(Post post, String optionId) async {
    if (_currentUser == null) return;
    try {
      final next = await PostService.voteOnPoll(
        postId: post.id,
        uid: _currentUser.uid,
        optionId: optionId,
      );
      _replacePost(post.copyWith(poll: next));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save vote: $e')),
        );
      }
    }
  }

  Future<void> _handleAddPollOption(Post post, String text) async {
    if (_currentUser == null) return;
    final canManage =
        post.authorUid == _currentUser.uid || _isAdmin;
    try {
      final next = await PostService.addPollOption(
        postId: post.id,
        uid: _currentUser.uid,
        text: text,
        authorOverride: canManage,
      );
      _replacePost(post.copyWith(poll: next));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add option: $e')),
        );
      }
    }
  }

  Future<void> _handleClosePoll(Post post) async {
    try {
      final next = await PostService.closePoll(post.id);
      _replacePost(post.copyWith(poll: next));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not close poll: $e')),
        );
      }
    }
  }

  Future<void> _handleLike(Post post) async {
    if (_currentUser == null) return;

    try {
      await PostService.toggleLike(
        postId: post.id,
        userUid: _currentUser.uid,
        userName: _currentUser.displayName ?? 'User',
        postAuthorUid: post.authorUid,
        postAuthorName: post.authorName,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _handleComment(Post post) async {
    if (_currentUser == null) return;

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => CommentsScreen(post: post),
      ),
    );

    if (result == true && mounted) {
      await _refreshPosts();
    }
  }

  Future<void> _handleEdit(Post post) async {
    if (_currentUser == null) return;

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => EditPostScreen(post: post),
      ),
    );

    if (result == true && mounted) {
      await _refreshPosts();
    }
  }

  Future<void> _handleDelete(Post post) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Post'),
        content: const Text('Are you sure you want to delete this post?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await PostService.deletePost(post.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Post deleted')),
          );
          await _refreshPosts();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: ${e.toString()}')),
          );
        }
      }
    }
  }
}

class _PostCard extends StatefulWidget {
  final Post post;
  final String currentUserUid;
  final bool isAdmin;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<String> onVotePoll;
  final ValueChanged<String> onAddPollOption;
  final VoidCallback onClosePoll;

  const _PostCard({
    required this.post,
    required this.currentUserUid,
    required this.isAdmin,
    required this.onLike,
    required this.onComment,
    required this.onEdit,
    required this.onDelete,
    required this.onVotePoll,
    required this.onAddPollOption,
    required this.onClosePoll,
  });

  @override
  State<_PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<_PostCard> {
  bool _isTextExpanded = false;

  @override
  Widget build(BuildContext context) {
    final isLiked = widget.post.isLikedBy(widget.currentUserUid);
    final isOwnPost = widget.post.authorUid == widget.currentUserUid;

    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Colors.grey[300]!,
            width: 0.5,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Author info and time
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundImage: widget.post.authorPhotoUrl != null
                      ? NetworkImage(widget.post.authorPhotoUrl!)
                      : null,
                  child: widget.post.authorPhotoUrl == null
                      ? Text(
                          widget.post.authorName[0].toUpperCase(),
                          style: const TextStyle(fontSize: 18),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.post.authorName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        widget.post.getTimeAgo(),
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                _PostOverflowMenu(
                  isOwnPost: isOwnPost,
                  isAdmin: widget.isAdmin,
                  onEdit: widget.onEdit,
                  onDelete: widget.onDelete,
                ),
              ],
            ),
          ),

          // Post text with expandable option
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final textSpan = TextSpan(
                  text: widget.post.text,
                  style: const TextStyle(fontSize: 15),
                );
                final textPainter = TextPainter(
                  text: textSpan,
                  maxLines: 3,
                  textDirection: TextDirection.ltr,
                )..layout(maxWidth: constraints.maxWidth);
                
                final isTextLong = textPainter.didExceedMaxLines;
                
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.post.text,
                      style: const TextStyle(fontSize: 15),
                      maxLines: _isTextExpanded ? null : 3,
                      overflow: _isTextExpanded ? null : TextOverflow.ellipsis,
                    ),
                    if (isTextLong)
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _isTextExpanded = !_isTextExpanded;
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            _isTextExpanded ? 'See less' : 'See more',
                            style: TextStyle(
                              fontSize: 14,
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),

          // Tagged members
          if (widget.post.taggedMembers.isNotEmpty) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  Icon(
                    Icons.person,
                    size: 14,
                    color: Colors.grey[600],
                  ),
                  ...widget.post.taggedMembers.map((member) {
                    return InkWell(
                      onTap: () => _navigateToMemberProfile(context, member.uid),
                      child: Text(
                        member.name,
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    );
                  }).expand((tagWidget) => [
                        tagWidget,
                        Text(
                          ', ',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ]).toList()
                    ..removeLast(), // Remove trailing comma
                ],
              ),
            ),
          ],

          // Post image (if exists) - full-width with 3:2 aspect ratio
          if (widget.post.imageUrl != null) ...[
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => _showFullImage(context, widget.post.imageUrl!),
              child: AspectRatio(
                aspectRatio: 1.5, // 3:2 ratio
                child: Image.network(
                  widget.post.imageUrl!,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  // Show placeholder immediately while image loads
                  frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                    if (wasSynchronouslyLoaded) return child;
                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: frame != null
                          ? child
                          : Container(
                              color: Colors.grey[200],
                              child: Center(
                                child: Icon(
                                  Icons.image,
                                  size: 48,
                                  color: Colors.grey[400],
                                ),
                              ),
                            ),
                    );
                  },
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      color: Colors.grey[200],
                      child: Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                              : null,
                        ),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Colors.grey[300],
                      child: const Center(
                        child: Icon(Icons.broken_image, size: 64),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],

          if (widget.post.poll != null) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: PostPollCard(
                poll: widget.post.poll!,
                currentUserUid: widget.currentUserUid,
                canManage: isOwnPost || widget.isAdmin,
                onVote: widget.onVotePoll,
                onAddOption: widget.onAddPollOption,
                onClose: (isOwnPost || widget.isAdmin) ? widget.onClosePoll : null,
                resolveNames: PostService.displayNamesFor,
              ),
            ),
          ],

          // Actions: Like and Comment
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(
              children: [
                // Like button
                InkWell(
                  onTap: widget.onLike,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          isLiked ? Icons.favorite : Icons.favorite_border,
                          color: isLiked ? Colors.red : Colors.grey[700],
                          size: 20,
                        ),
                        if (widget.post.likesCount > 0) ...[
                          const SizedBox(width: 4),
                          Text(
                            '${widget.post.likesCount}',
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(width: 16),

                // Comment button
                InkWell(
                  onTap: widget.onComment,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          Icons.mode_comment_outlined,
                          color: Colors.grey[700],
                          size: 20,
                        ),
                        if (widget.post.commentsCount > 0) ...[
                          const SizedBox(width: 4),
                          Text(
                            '${widget.post.commentsCount}',
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showFullImage(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => _FullScreenImageView(imageUrl: imageUrl),
      ),
    );
  }

  Future<void> _navigateToMemberProfile(BuildContext context, String memberUid) async {
    try {
      // Fetch member data from Firestore
      final doc = await FirebaseService.firestore
          .collection('users')
          .doc(memberUid)
          .get();
      
      if (!doc.exists) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Member profile not found')),
          );
        }
        return;
      }

      final userData = doc.data() as Map<String, dynamic>;
      userData['name'] = userData['displayName'] ?? userData['name'] ?? 'Unknown';
      
      if (context.mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => UserDetailScreen(
              userId: memberUid,
              userData: userData,
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading profile: $e')),
        );
      }
    }
  }
}

class _DesktopMasonry extends StatelessWidget {
  final int columns;
  final List<Widget> children;

  const _DesktopMasonry({required this.columns, required this.children});

  @override
  Widget build(BuildContext context) {
    final cols = List.generate(columns, (_) => <Widget>[]);
    for (var i = 0; i < children.length; i++) {
      cols[i % columns].add(children[i]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var c = 0; c < columns; c++) ...[
          if (c > 0) const SizedBox(width: 16),
          Expanded(
            child: Column(
              children: [
                for (var i = 0; i < cols[c].length; i++) ...[
                  if (i > 0) const SizedBox(height: 16),
                  cols[c][i],
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Desktop-optimized post card for grid layout
class DesktopPostCard extends StatefulWidget {
  final Post post;
  final String currentUserUid;
  final bool isAdmin;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<String> onVotePoll;
  final ValueChanged<String> onAddPollOption;
  final VoidCallback onClosePoll;

  const DesktopPostCard({
    super.key,
    required this.post,
    required this.currentUserUid,
    required this.isAdmin,
    required this.onLike,
    required this.onComment,
    required this.onEdit,
    required this.onDelete,
    required this.onVotePoll,
    required this.onAddPollOption,
    required this.onClosePoll,
  });

  @override
  State<DesktopPostCard> createState() => _DesktopPostCardState();
}

class _DesktopPostCardState extends State<DesktopPostCard> {
  @override
  Widget build(BuildContext context) {
    final isLiked = widget.post.isLikedBy(widget.currentUserUid);
    final isOwnPost = widget.post.authorUid == widget.currentUserUid;
    final hasImage = widget.post.imageUrl != null;
    final hasPoll = widget.post.poll != null;

    return Card(
      elevation: 2,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _showPostDetail(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasImage)
              AspectRatio(
                aspectRatio: 4 / 3,
                child: Image.network(
                  widget.post.imageUrl!,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Colors.grey[200],
                      child: const Center(
                        child: Icon(Icons.broken_image, size: 48),
                      ),
                    );
                  },
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundImage: widget.post.authorPhotoUrl != null
                            ? NetworkImage(widget.post.authorPhotoUrl!)
                            : null,
                        child: widget.post.authorPhotoUrl == null
                            ? Text(
                                widget.post.authorName[0].toUpperCase(),
                                style: const TextStyle(fontSize: 12),
                              )
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.post.authorName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              widget.post.getTimeAgo(),
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _PostOverflowMenu(
                        isOwnPost: isOwnPost,
                        isAdmin: widget.isAdmin,
                        onEdit: widget.onEdit,
                        onDelete: widget.onDelete,
                        iconSize: 18,
                      ),
                    ],
                  ),
                  if (widget.post.text.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      widget.post.text,
                      style: const TextStyle(fontSize: 13),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (hasPoll) ...[
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () {},
                      child: PostPollCard(
                        poll: widget.post.poll!,
                        currentUserUid: widget.currentUserUid,
                        canManage: isOwnPost || widget.isAdmin,
                        onVote: widget.onVotePoll,
                        onAddOption: widget.onAddPollOption,
                        onClose: (isOwnPost || widget.isAdmin)
                            ? widget.onClosePoll
                            : null,
                        resolveNames: PostService.displayNamesFor,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      InkWell(
                        onTap: widget.onLike,
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isLiked
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: isLiked
                                    ? Colors.red
                                    : Colors.grey[600],
                                size: 18,
                              ),
                              if (widget.post.likesCount > 0) ...[
                                const SizedBox(width: 4),
                                Text(
                                  '${widget.post.likesCount}',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      InkWell(
                        onTap: widget.onComment,
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.mode_comment_outlined,
                                color: Colors.grey[600],
                                size: 18,
                              ),
                              if (widget.post.commentsCount > 0) ...[
                                const SizedBox(width: 4),
                                Text(
                                  '${widget.post.commentsCount}',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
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
          ],
        ),
      ),
    );
  }

  void _showPostDetail(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
          child: _PostDetailDialog(
            post: widget.post,
            currentUserUid: widget.currentUserUid,
            isAdmin: widget.isAdmin,
            onLike: widget.onLike,
            onComment: widget.onComment,
            onVotePoll: widget.onVotePoll,
            onAddPollOption: widget.onAddPollOption,
            onClosePoll: widget.onClosePoll,
          ),
        ),
      ),
    );
  }
}

/// Post detail dialog for desktop view
class _PostDetailDialog extends StatelessWidget {
  final Post post;
  final String currentUserUid;
  final bool isAdmin;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final ValueChanged<String> onVotePoll;
  final ValueChanged<String> onAddPollOption;
  final VoidCallback onClosePoll;

  const _PostDetailDialog({
    required this.post,
    required this.currentUserUid,
    required this.isAdmin,
    required this.onLike,
    required this.onComment,
    required this.onVotePoll,
    required this.onAddPollOption,
    required this.onClosePoll,
  });

  @override
  Widget build(BuildContext context) {
    final isLiked = post.isLikedBy(currentUserUid);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with close button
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
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),

        const Divider(height: 1),

        // Post content
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  post.text,
                  style: const TextStyle(fontSize: 15),
                ),
                if (post.imageUrl != null) ...[
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      post.imageUrl!,
                      width: double.infinity,
                      fit: BoxFit.contain,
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
                      ...post.taggedMembers.map((member) {
                        return Text(
                          member.name,
                          style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w500,
                          ),
                        );
                      }).expand((tagWidget) => [
                            tagWidget,
                            Text(', ', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                          ]).toList()
                        ..removeLast(),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),

        const Divider(height: 1),

        // Actions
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
                label: Text('${post.likesCount} ${post.likesCount == 1 ? 'Like' : 'Likes'}'),
              ),
              const SizedBox(width: 16),
              TextButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  onComment();
                },
                icon: const Icon(Icons.mode_comment_outlined),
                label: Text('${post.commentsCount} ${post.commentsCount == 1 ? 'Comment' : 'Comments'}'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FullScreenImageView extends StatelessWidget {
  final String imageUrl;

  const _FullScreenImageView({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 4.0,
          child: Image.network(
            imageUrl,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                color: Colors.grey[900],
                child: const Center(
                  child: Icon(Icons.broken_image, size: 64, color: Colors.white),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PostOverflowMenu extends StatelessWidget {
  final bool isOwnPost;
  final bool isAdmin;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final double? iconSize;

  const _PostOverflowMenu({
    required this.isOwnPost,
    required this.isAdmin,
    required this.onEdit,
    required this.onDelete,
    this.iconSize,
  });

  @override
  Widget build(BuildContext context) {
    if (!isOwnPost && !isAdmin) {
      return const SizedBox.shrink();
    }

    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert, size: iconSize),
      tooltip: 'Post options',
      onSelected: (value) {
        if (value == 'edit') {
          onEdit();
        } else if (value == 'delete') {
          onDelete();
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit_outlined, size: 20),
              SizedBox(width: 12),
              Text('Edit'),
            ],
          ),
        ),
        if (isOwnPost)
          const PopupMenuItem(
            value: 'delete',
            child: Row(
              children: [
                Icon(Icons.delete_outline, size: 20, color: Colors.red),
                SizedBox(width: 12),
                Text('Delete', style: TextStyle(color: Colors.red)),
              ],
            ),
          ),
      ],
    );
  }
}
