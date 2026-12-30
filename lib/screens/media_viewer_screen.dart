import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final String? currentUserUid;
  final bool isAdmin;
  final Future<void> Function(GalleryMedia media)? onDelete;

  const MediaViewerScreen({
    super.key,
    required this.mediaList,
    this.initialIndex = 0,
    this.onPageChanged,
    this.currentUserUid,
    this.isAdmin = false,
    this.onDelete,
  });

  @override
  State<MediaViewerScreen> createState() => _MediaViewerScreenState();
}

class _MediaViewerScreenState extends State<MediaViewerScreen> {
  static const _stripThumb = 64.0;
  static const _stripGap = 8.0;

  late PageController _pageController;
  final ScrollController _stripController = ScrollController();
  final TransformationController _transform = TransformationController();
  late List<GalleryMedia> _items;
  late int _currentIndex;
  bool _showInfo = true;
  double _scale = 1.0;

  @override
  void initState() {
    super.initState();
    _items = List.of(widget.mediaList);
    _currentIndex = widget.initialIndex.clamp(0, _items.isEmpty ? 0 : _items.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollStripTo(_currentIndex));
  }

  @override
  void didUpdateWidget(MediaViewerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mediaList != widget.mediaList) {
      _items = List.of(widget.mediaList);
      if (_items.isEmpty) return;
      if (_currentIndex >= _items.length) {
        _currentIndex = _items.length - 1;
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _stripController.dispose();
    _transform.dispose();
    super.dispose();
  }

  String? get _viewerUid {
    if (widget.currentUserUid != null) return widget.currentUserUid;
    try {
      return FirebaseService.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  bool get _hasMany => _items.length > 1;

  bool get _zoomed => _scale > 1.01;

  String get _scaleLabel {
    if (_scale >= 3.5) return '4×';
    if (_scale >= 1.5) return '2×';
    return '1×';
  }

  GalleryMedia get _current => _items[_currentIndex];

  bool get _canDeleteCurrent {
    final uid = _viewerUid ?? '';
    if (_items.isEmpty) return false;
    return _current.canDelete(uid: uid, isAdmin: widget.isAdmin);
  }

  void _setScale(double next) {
    final clamped = next.clamp(1.0, 4.0);
    setState(() {
      _scale = clamped;
      _transform.value = Matrix4.identity()
        ..scaleByDouble(clamped, clamped, clamped, 1);
    });
  }

  void _zoomIn() => _setScale(_scale < 2 ? 2 : 4);

  void _zoomOut() => _setScale(_scale > 2 ? 2 : 1);

  void _resetZoom() => _setScale(1);

  Future<void> _toggleLike(GalleryMedia media) async {
    final uid = _viewerUid;
    if (uid == null || uid.isEmpty) return;

    await GalleryService.toggleLike(
      media.galleryId,
      media.id,
      uid,
    );
  }

  void _goTo(int index) {
    if (index < 0 || index >= _items.length) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _confirmDelete(GalleryMedia media) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this item?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      if (widget.onDelete != null) {
        await widget.onDelete!(media);
      } else {
        final ok = await GalleryService.deleteMedia(media.galleryId, media.id);
        if (!ok) throw Exception('Delete failed');
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete.')),
      );
      return;
    }
    if (!mounted) return;
    setState(() {
      _items.removeWhere((item) => item.id == media.id);
      if (_currentIndex >= _items.length) {
        _currentIndex = _items.isEmpty ? 0 : _items.length - 1;
      }
    });
    if (_items.isEmpty) {
      Navigator.pop(context);
      return;
    }
    if (_pageController.hasClients) {
      _pageController.jumpToPage(_currentIndex);
    }
    _resetZoom();
    widget.onPageChanged?.call(_items[_currentIndex].id);
  }

  void _scrollStripTo(int index) {
    if (!_stripController.hasClients) return;
    final viewport = _stripController.position.viewportDimension;
    final target = index * (_stripThumb + _stripGap) - (viewport - _stripThumb) / 2;
    _stripController.animateTo(
      target.clamp(0.0, _stripController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: SizedBox.shrink(),
      );
    }
    final padding = MediaQuery.of(context).padding;
    final stripHeight = _hasMany ? _stripThumb + 16 + padding.bottom : padding.bottom;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            _goTo(_currentIndex - 1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            _goTo(_currentIndex + 1),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                itemCount: _items.length,
                physics: _zoomed
                    ? const NeverScrollableScrollPhysics()
                    : const PageScrollPhysics(),
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                    _scale = 1.0;
                    _transform.value = Matrix4.identity();
                  });
                  _scrollStripTo(index);
                  if (index >= 0 && index < _items.length) {
                    widget.onPageChanged?.call(_items[index].id);
                  }
                },
                itemBuilder: (context, index) {
                  final media = _items[index];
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
              AnimatedOpacity(
                opacity: _showInfo ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 300),
                child: Container(
                  padding: EdgeInsets.only(
                    top: padding.top + 8,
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
                        '${_currentIndex + 1} / ${_items.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 16),
                      ),
                      const Spacer(),
                      if (_canDeleteCurrent)
                        IconButton(
                          key: const Key('photo-delete'),
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete_outline, color: Colors.white),
                          onPressed: () => _confirmDelete(_current),
                        ),
                      IconButton(
                        key: const Key('photo-share'),
                        tooltip: 'Share',
                        icon: const Icon(Icons.share, color: Colors.white),
                        onPressed: () {
                          final media = _items[_currentIndex];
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
              if (_hasMany) ...[
                Positioned(
                  left: 8,
                  top: 0,
                  bottom: stripHeight,
                  child: Center(
                    child: _navButton(
                      key: const Key('album-prev'),
                      icon: Icons.chevron_left,
                      onPressed: _currentIndex == 0
                          ? null
                          : () => _goTo(_currentIndex - 1),
                    ),
                  ),
                ),
                Positioned(
                  right: 8,
                  top: 0,
                  bottom: stripHeight,
                  child: Center(
                    child: _navButton(
                      key: const Key('album-next'),
                      icon: Icons.chevron_right,
                      onPressed: _currentIndex == _items.length - 1
                          ? null
                          : () => _goTo(_currentIndex + 1),
                    ),
                  ),
                ),
              ],
              AnimatedPositioned(
                duration: const Duration(milliseconds: 300),
                left: 0,
                right: 0,
                bottom: _showInfo ? stripHeight : stripHeight - 160,
                child: IgnorePointer(
                  ignoring: !_showInfo,
                  child: Opacity(
                    opacity: _showInfo ? 1 : 0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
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
                      child: _buildInfoPanel(_items[_currentIndex]),
                    ),
                  ),
                ),
              ),
              if (_items.isNotEmpty && _current.type == MediaType.image)
                Positioned(
                  right: 12,
                  top: padding.top + 56,
                  child: _buildZoomControls(),
                ),
              if (_hasMany)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _buildFilmstrip(padding.bottom),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildZoomControls() {
    return Material(
      color: Colors.black.withOpacity(0.45),
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              key: const Key('album-zoom-in'),
              tooltip: 'Zoom in',
              icon: const Icon(Icons.add, color: Colors.white),
              onPressed: _scale >= 4 ? null : _zoomIn,
            ),
            GestureDetector(
              key: const Key('album-zoom-reset'),
              onTap: _zoomed ? _resetZoom : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  _scaleLabel,
                  key: const Key('album-zoom-label'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            IconButton(
              key: const Key('album-zoom-out'),
              tooltip: 'Zoom out',
              icon: const Icon(Icons.remove, color: Colors.white),
              onPressed: _scale <= 1 ? null : _zoomOut,
            ),
          ],
        ),
      ),
    );
  }

  Widget _navButton({
    required Key key,
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return Material(
      color: Colors.black.withOpacity(onPressed == null ? 0.2 : 0.45),
      shape: const CircleBorder(),
      child: IconButton(
        key: key,
        tooltip: icon == Icons.chevron_left ? 'Previous' : 'Next',
        icon: Icon(icon, color: Colors.white, size: 32),
        onPressed: onPressed,
      ),
    );
  }

  Widget _buildFilmstrip(double bottomInset) {
    return Container(
      key: const Key('album-filmstrip'),
      height: _stripThumb + 16 + bottomInset,
      padding: EdgeInsets.only(bottom: bottomInset, top: 8),
      color: Colors.black.withOpacity(0.72),
      child: ListView.separated(
        controller: _stripController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(width: _stripGap),
        itemBuilder: (context, index) {
          final media = _items[index];
          final selected = index == _currentIndex;
          return GestureDetector(
            key: Key('album-filmstrip-${media.id}'),
            onTap: () => _goTo(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: _stripThumb,
              height: _stripThumb,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: selected ? Colors.white : Colors.white24,
                  width: selected ? 2.5 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: _buildStripThumb(media),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStripThumb(GalleryMedia media) {
    final url = media.type == MediaType.image ? media.url : media.thumbnailUrl;
    if (url == null || url.isEmpty) {
      return ColoredBox(
        color: Colors.grey.shade800,
        child: Icon(
          media.type == MediaType.video ? Icons.videocam : Icons.image,
          color: Colors.white54,
        ),
      );
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => ColoredBox(
        color: Colors.grey.shade800,
        child: Icon(
          media.type == MediaType.video ? Icons.videocam : Icons.broken_image,
          color: Colors.white54,
        ),
      ),
    );
  }

  Widget _buildMediaWidget(GalleryMedia media) {
    if (media.type == MediaType.image) {
      return InteractiveViewer(
        transformationController: _transform,
        minScale: 1.0,
        maxScale: 4.0,
        panEnabled: _zoomed,
        onInteractionUpdate: (details) {
          final next = _transform.value.getMaxScaleOnAxis();
          if ((next - _scale).abs() > 0.05) {
            setState(() => _scale = next);
          }
        },
        onInteractionEnd: (_) {
          final next = _transform.value.getMaxScaleOnAxis();
          final snapped = next < 1.5 ? 1.0 : next < 3.0 ? 2.0 : 4.0;
          _setScale(snapped);
        },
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
    final uid = _viewerUid;
    final isLiked = uid != null && media.isLikedBy(uid);
    final initial = media.uploadedByName.trim().isEmpty
        ? '?'
        : media.uploadedByName.trim()[0].toUpperCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppTheme.primaryMedium,
              child: Text(
                initial,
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
                  if (media.contributorLabel.isNotEmpty)
                    Text(
                      media.contributorLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  if (media.uploadedAtLabel.isNotEmpty)
                    Text(
                      media.uploadedAtLabel,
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
  bool _isAdmin = false;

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
    _isAdmin = isAdmin;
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
      isAdmin: _isAdmin,
      onDelete: (media) async {
        final ok = await GalleryService.deleteMedia(media.galleryId, media.id);
        if (!ok) throw Exception('Delete failed');
      },
      onPageChanged: (mediaId) => AppNavigator.replace(
        AppPaths.albumMedia(widget.albumId, mediaId),
      ),
    );
  }
}
