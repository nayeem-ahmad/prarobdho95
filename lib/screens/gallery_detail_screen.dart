import 'dart:async';

import 'package:flutter/material.dart';
import '../app_navigator.dart';
import '../models/gallery.dart';
import '../models/gallery_media.dart';
import '../services/firebase_service.dart';
import '../services/gallery_service.dart';
import '../services/role_service.dart';
import '../utils/app_links.dart';
import '../utils/app_paths.dart';
import '../widgets/media_upload_dialog.dart';
import 'media_viewer_screen.dart';
import '../theme/app_theme.dart';

class GalleryDetailScreen extends StatefulWidget {
  final Gallery gallery;
  final bool? isAdmin;
  final List<GalleryMedia>? media;
  final ValueChanged<String>? onOpenMedia;
  final String? currentUserUid;
  final Future<void> Function(List<String> ids)? onDeleteMedia;

  const GalleryDetailScreen({
    super.key,
    required this.gallery,
    this.isAdmin,
    this.media,
    this.onOpenMedia,
    this.currentUserUid,
    this.onDeleteMedia,
  });

  @override
  State<GalleryDetailScreen> createState() => _GalleryDetailScreenState();
}

class _GalleryDetailScreenState extends State<GalleryDetailScreen> {
  bool _isAdmin = false;
  bool _mediaLoading = true;
  Object? _mediaError;
  List<GalleryMedia> _streamMedia = const [];
  StreamSubscription<List<GalleryMedia>>? _mediaSub;
  bool _selecting = false;
  final Set<String> _selected = {};
  final Set<String> _removedIds = {};

  Gallery get gallery => widget.gallery;

  String? get _viewerUid {
    if (widget.currentUserUid != null) return widget.currentUserUid;
    try {
      return FirebaseService.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  List<GalleryMedia> get _sourceMedia {
    final source = widget.media ?? _streamMedia;
    return source.where((item) => !_removedIds.contains(item.id)).toList();
  }

  bool get _canSelect {
    final uid = _viewerUid ?? '';
    return _sourceMedia.any(
      (item) => item.canDelete(uid: uid, isAdmin: _isAdmin),
    );
  }

  @override
  void initState() {
    super.initState();
    final injected = widget.isAdmin;
    if (injected != null) {
      _isAdmin = injected;
    } else {
      RoleService.isAdmin().then((value) {
        if (mounted) setState(() => _isAdmin = value);
      });
    }
    if (widget.media != null) {
      _mediaLoading = false;
    } else {
      _mediaSub = GalleryService.streamGalleryMedia(gallery.id).listen(
        (list) {
          if (!mounted) return;
          setState(() {
            _streamMedia = list;
            _mediaLoading = false;
            _mediaError = null;
          });
        },
        onError: (error) {
          if (!mounted) return;
          setState(() {
            _mediaError = error;
            _mediaLoading = false;
          });
        },
      );
    }
  }

  @override
  void dispose() {
    _mediaSub?.cancel();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App bar with cover image
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            backgroundColor: AppTheme.primaryColor,
            actions: [
              if (_selecting)
                TextButton(
                  key: const Key('album-select-cancel'),
                  onPressed: _exitSelect,
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.white),
                  ),
                )
              else ...[
                if (_canSelect)
                  IconButton(
                    key: const Key('album-select'),
                    tooltip: 'Select',
                    icon: const Icon(Icons.check_circle_outline),
                    onPressed: () {
                      setState(() {
                        _selecting = true;
                        _selected.clear();
                      });
                    },
                  ),
                IconButton(
                  key: const Key('album-share'),
                  tooltip: 'Share',
                  icon: const Icon(Icons.share),
                  onPressed: () => AppLinks.copyOrShare(
                    context,
                    AppPaths.album(gallery.id),
                  ),
                ),
              ],
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                gallery.title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  shadows: [
                    Shadow(
                      color: Colors.black54,
                      offset: Offset(0, 1),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (gallery.coverImageUrl != null)
                    Image.network(
                      gallery.coverImageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: AppTheme.primaryMedium,
                          child: const Icon(
                            Icons.photo_library,
                            size: 80,
                            color: Colors.white,
                          ),
                        );
                      },
                    )
                  else
                    Container(
                      color: AppTheme.primaryMedium,
                      child: const Icon(
                        Icons.photo_library,
                        size: 80,
                        color: Colors.white,
                      ),
                    ),
                  // Gradient overlay
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.7),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Gallery info
          SliverToBoxAdapter(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (gallery.description.isNotEmpty) ...[
                    Text(
                      gallery.description,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      Icon(Icons.event, size: 18, color: Colors.grey.shade600),
                      const SizedBox(width: 8),
                      Text(
                        _formatDate(gallery.occasionDate),
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Icon(Icons.people, size: 18, color: Colors.grey.shade600),
                      const SizedBox(width: 8),
                      Text(
                        '${gallery.contributorsCount} contributors',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Divider(),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.photo, size: 18, color: AppTheme.primaryColor),
                      const SizedBox(width: 8),
                      Text(
                        '${_mediaLoading ? gallery.mediaCount : _sourceMedia.length} Photos & Videos',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (_mediaError != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 64,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Error loading media',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
            )
          else if (_mediaLoading)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else
            _mediaContentSliver(context, _sourceMedia),

          // Bottom padding for FAB
          const SliverToBoxAdapter(
            child: SizedBox(height: 80),
          ),
        ],
      ),
      floatingActionButton: !_selecting && gallery.canUpload(isAdmin: _isAdmin)
          ? FloatingActionButton.extended(
              onPressed: () => _showUploadDialog(context),
              backgroundColor: AppTheme.primaryColor,
              icon: const Icon(Icons.add_a_photo),
              label: const Text('Add Photos'),
            )
          : null,
      bottomNavigationBar: _selecting
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  key: const Key('album-delete-selected'),
                  onPressed: _selected.isEmpty
                      ? null
                      : () => _confirmDelete(_selected.toList()),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(
                    _selected.length <= 1
                        ? 'Delete'
                        : 'Delete ${_selected.length}',
                  ),
                ),
              ),
            )
          : null,
    );
  }

  Widget _mediaContentSliver(
    BuildContext context,
    List<GalleryMedia> mediaList,
  ) {
    if (mediaList.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(48),
          child: Column(
            children: [
              Icon(
                Icons.add_photo_alternate,
                size: 80,
                color: Colors.grey.shade300,
              ),
              const SizedBox(height: 16),
              Text(
                'No photos yet',
                style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 8),
              Text(
                'Be the first to add photos!',
                style: TextStyle(color: Colors.grey.shade500),
              ),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.all(8),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 4,
          mainAxisSpacing: 4,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final media = mediaList[index];
            return _buildMediaThumbnail(context, media, mediaList, index);
          },
          childCount: mediaList.length,
        ),
      ),
    );
  }

  Widget _buildMediaThumbnail(
    BuildContext context,
    GalleryMedia media,
    List<GalleryMedia> allMedia,
    int index,
  ) {
    final uid = _viewerUid ?? '';
    final deletable = media.canDelete(uid: uid, isAdmin: _isAdmin);
    final selected = _selected.contains(media.id);

    return GestureDetector(
      key: Key('album-media-${media.id}'),
      onTap: () {
        if (_selecting) {
          if (!deletable) return;
          setState(() {
            if (selected) {
              _selected.remove(media.id);
            } else {
              _selected.add(media.id);
            }
          });
          return;
        }
        if (widget.onOpenMedia != null) {
          widget.onOpenMedia!(media.id);
          return;
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MediaViewerScreen(
              mediaList: allMedia,
              initialIndex: index,
              currentUserUid: _viewerUid,
              isAdmin: _isAdmin,
              onDelete: (item) => _deleteItems([item.id]),
            ),
          ),
        );
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Thumbnail
          if (media.type == MediaType.image)
            Image.network(
              media.url,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: Colors.grey.shade300,
                  child: const Icon(Icons.broken_image, color: Colors.grey),
                );
              },
            )
          else
            Stack(
              fit: StackFit.expand,
              children: [
                if (media.thumbnailUrl != null)
                  Image.network(
                    media.thumbnailUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey.shade300,
                        child: const Icon(Icons.videocam, color: Colors.grey, size: 40),
                      );
                    },
                  )
                else
                  Container(
                    color: Colors.grey.shade300,
                    child: const Icon(Icons.videocam, color: Colors.grey, size: 40),
                  ),
                // Play icon overlay
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.play_arrow, color: Colors.white, size: 32),
                  ),
                ),
              ],
            ),

          if (media.likes > 0)
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.favorite, size: 12, color: Colors.red),
                    const SizedBox(width: 4),
                    Text(
                      '${media.likes}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              key: Key('album-media-meta-${media.id}'),
              padding: const EdgeInsets.fromLTRB(6, 18, 6, 6),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (media.contributorLabel.isNotEmpty)
                    Text(
                      media.contributorLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (media.uploadedAtLabel.isNotEmpty)
                    Text(
                      media.uploadedAtLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (_selecting && deletable)
            Positioned(
              top: 6,
              left: 6,
              child: Container(
                key: Key('album-media-check-${media.id}'),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: selected ? AppTheme.primaryColor : Colors.black54,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: selected
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : null,
              ),
            ),
        ],
      ),
    );
  }

  void _exitSelect() {
    setState(() {
      _selecting = false;
      _selected.clear();
    });
  }

  Future<void> _confirmDelete(List<String> ids) async {
    if (ids.isEmpty) return;
    final title =
        ids.length == 1 ? 'Delete this item?' : 'Delete ${ids.length} items?';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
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
    await _deleteItems(ids);
  }

  Future<void> _deleteItems(List<String> ids) async {
    if (ids.isEmpty) return;
    try {
      if (widget.onDeleteMedia != null) {
        await widget.onDeleteMedia!(ids);
      } else {
        final ok = await GalleryService.deleteMediaItems(gallery.id, ids);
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
      _removedIds.addAll(ids);
      _selected.removeAll(ids);
      _selecting = false;
    });
  }

  void _showUploadDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => MediaUploadDialog(gallery: gallery),
    );
  }
}

class GalleryByIdScreen extends StatefulWidget {
  const GalleryByIdScreen({super.key, required this.galleryId});

  final String galleryId;

  @override
  State<GalleryByIdScreen> createState() => _GalleryByIdScreenState();
}

class _GalleryByIdScreenState extends State<GalleryByIdScreen> {
  Gallery? _gallery;
  bool _loading = true;
  bool _missingReported = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(GalleryByIdScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.galleryId != widget.galleryId) {
      _missingReported = false;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final isAdmin = await RoleService.isAdmin();
    final gallery = await GalleryService.getGallery(widget.galleryId);
    if (!mounted) return;
    final allowed = gallery != null && (gallery.isPublished || isAdmin);
    setState(() {
      _gallery = allowed ? gallery : null;
      _loading = false;
    });
    if (!allowed) {
      _reportMissing();
    }
  }

  void _reportMissing() {
    if (_missingReported) return;
    _missingReported = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This album is no longer available.')),
      );
      AppNavigator.replace(AppPaths.albums);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppTheme.primaryLighter,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final gallery = _gallery;
    if (gallery == null) {
      return const Scaffold(
        backgroundColor: AppTheme.primaryLighter,
        body: SizedBox.shrink(),
      );
    }
    return GalleryDetailScreen(
      gallery: gallery,
      onOpenMedia: (mediaId) => AppNavigator.go(
        AppPaths.albumMedia(gallery.id, mediaId),
      ),
    );
  }
}
