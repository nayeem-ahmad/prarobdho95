import 'package:flutter/material.dart';
import '../app_navigator.dart';
import '../models/gallery_media.dart';
import '../services/gallery_service.dart';
import '../services/firebase_service.dart';
import '../services/role_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_links.dart';
import '../utils/app_paths.dart';

class MediaViewerScreen extends StatefulWidget {
  final List<GalleryMedia> mediaList;
  final int initialIndex;
  final ValueChanged<String>? onPageChanged;

  const MediaViewerScreen({
    super.key,
    required this.mediaList,
    this.initialIndex = 0,
    this.onPageChanged,
  });

  @override
  State<MediaViewerScreen> createState() => _MediaViewerScreenState();
}

class _MediaViewerScreenState extends State<MediaViewerScreen> {
  late PageController _pageController;
  late int _currentIndex;
  bool _showInfo = true;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _toggleLike(GalleryMedia media) async {
    final currentUser = FirebaseService.currentUser;
    if (currentUser == null) return;

    await GalleryService.toggleLike(
      media.galleryId,
      media.id,
      currentUser.uid,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Media viewer
          PageView.builder(
            controller: _pageController,
            itemCount: widget.mediaList.length,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
              if (index >= 0 && index < widget.mediaList.length) {
                widget.onPageChanged?.call(widget.mediaList[index].id);
              }
            },
            itemBuilder: (context, index) {
              final media = widget.mediaList[index];
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _showInfo = !_showInfo;
                  });
                },
                child: Center(
                  child: _buildMediaWidget(media),
                ),
              );
            },
          ),

          // Top bar
          AnimatedOpacity(
            opacity: _showInfo ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 300),
            child: Container(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 8,
                left: 8,
                right: 8,
                bottom: 8,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.7),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  Text(
                    '${_currentIndex + 1} / ${widget.mediaList.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                  const Spacer(),
                  IconButton(
                    key: const Key('photo-share'),
                    tooltip: 'Share',
                    icon: const Icon(Icons.share, color: Colors.white),
                    onPressed: () {
                      final media = widget.mediaList[_currentIndex];
                      AppLinks.copyOrShare(
                        context,
                        AppPaths.albumMedia(media.galleryId, media.id),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // Bottom info bar
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            bottom: _showInfo ? 0 : -200,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(context).padding.bottom + 16,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withOpacity(0.8),
                    Colors.transparent,
                  ],
                ),
              ),
              child: _buildInfoPanel(widget.mediaList[_currentIndex]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaWidget(GalleryMedia media) {
    if (media.type == MediaType.image) {
      return InteractiveViewer(
        minScale: 0.5,
        maxScale: 4.0,
        child: Image.network(
          media.url,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.broken_image, size: 64, color: Colors.white54),
                  SizedBox(height: 16),
                  Text(
                    'Failed to load image',
                    style: TextStyle(color: Colors.white54),
                  ),
                ],
              ),
            );
          },
        ),
      );
    } else {
      // For video, show thumbnail with play button
      // Note: Full video playback would require video_player package
      return Stack(
        fit: StackFit.expand,
        children: [
          if (media.thumbnailUrl != null)
            Image.network(
              media.thumbnailUrl!,
              fit: BoxFit.contain,
            )
          else
            const Center(
              child: Icon(Icons.videocam, size: 100, color: Colors.white54),
            ),
          Center(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.play_arrow, color: Colors.white, size: 64),
            ),
          ),
          const Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: Text(
              'Video playback not yet implemented',
              style: TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      );
    }
  }

  Widget _buildInfoPanel(GalleryMedia media) {
    final currentUser = FirebaseService.currentUser;
    final isLiked = currentUser != null && media.isLikedBy(currentUser.uid);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Uploader info
        Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppTheme.primaryMedium,
              child: Text(
                media.uploadedByName[0].toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    media.uploadedByName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    _formatDate(media.uploadedAt),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            // Like button
            IconButton(
              onPressed: () => _toggleLike(media),
              icon: Icon(
                isLiked ? Icons.favorite : Icons.favorite_border,
                color: isLiked ? Colors.red : Colors.white,
                size: 28,
              ),
            ),
            if (media.likes > 0)
              Text(
                '${media.likes}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
        if (media.overallComment.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            media.overallComment,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
        if (media.caption.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            media.caption,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
            ),
          ),
        ],
      ],
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return '${difference.inMinutes}m ago';
      }
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[date.month - 1]} ${date.day}, ${date.year}';
    }
  }
}

class AlbumMediaByIdScreen extends StatefulWidget {
  const AlbumMediaByIdScreen({
    super.key,
    required this.albumId,
    required this.mediaId,
  });

  final String albumId;
  final String mediaId;

  @override
  State<AlbumMediaByIdScreen> createState() => _AlbumMediaByIdScreenState();
}

class _AlbumMediaByIdScreenState extends State<AlbumMediaByIdScreen> {
  List<GalleryMedia> _media = const [];
  bool _loading = true;
  bool _missingReported = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(AlbumMediaByIdScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.albumId != widget.albumId) {
      _missingReported = false;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final gallery = await GalleryService.getGallery(widget.albumId);
    final isAdmin = await RoleService.isAdmin();
    if (!mounted) return;
    if (gallery == null || (!gallery.isPublished && !isAdmin)) {
      setState(() => _loading = false);
      _reportMissing(AppPaths.albums);
      return;
    }
    final media = await GalleryService.streamGalleryMedia(widget.albumId).first;
    if (!mounted) return;
    final index = media.indexWhere((item) => item.id == widget.mediaId);
    setState(() {
      _media = media;
      _loading = false;
    });
    if (index < 0) {
      _reportMissing(AppPaths.album(widget.albumId));
    }
  }

  void _reportMissing(String parent) {
    if (_missingReported) return;
    _missingReported = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This photo is no longer available.')),
      );
      AppNavigator.replace(parent);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final index = _media.indexWhere((item) => item.id == widget.mediaId);
    if (index < 0) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: SizedBox.shrink(),
      );
    }
    return MediaViewerScreen(
      key: ValueKey('album-media-${widget.albumId}'),
      mediaList: _media,
      initialIndex: index,
      onPageChanged: (mediaId) => AppNavigator.replace(
        AppPaths.albumMedia(widget.albumId, mediaId),
      ),
    );
  }
}
