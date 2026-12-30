import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/cloudinary_service.dart';
import '../services/post_service.dart';
import '../services/firebase_service.dart';
import '../services/role_service.dart';
import '../models/poll.dart';
import '../models/post.dart';
import '../models/post_image_layout.dart';
import '../models/post_text_background.dart';
import '../app_navigator.dart';
import '../widgets/markdown_composer.dart';
import '../widgets/member_tag_selector.dart';
import '../widgets/poll_composer.dart';
import '../widgets/post_background_canvas.dart';
import '../widgets/post_background_picker.dart';
import '../widgets/post_date_time_field.dart';
import '../widgets/post_image_collage.dart';
import '../widgets/post_layout_picker.dart';
import '../widgets/post_photo_strip.dart';

class CreatePostScreen extends StatefulWidget {
  final bool isModal;
  
  const CreatePostScreen({super.key, this.isModal = false});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _textController = TextEditingController();
  final _currentUser = FirebaseService.currentUser;
  final _imagePicker = ImagePicker();
  
  final List<PostDraftImage> _images = [];
  PostImageLayout _layout = PostImageLayout.auto;
  PostTextBackground? _background;
  bool _isSubmitting = false;
  bool _isUploadingImage = false;
  double _uploadProgress = 0;
  bool _isAdmin = false;
  List<TaggedMember> _taggedMembers = [];
  late DateTime _postDateTime;
  bool _pollEnabled = false;
  bool _allowMultiple = false;
  bool _allowAddOptions = true;
  DateTime? _closesAt;
  final List<TextEditingController> _optionControllers = [
    TextEditingController(),
    TextEditingController(),
  ];

  @override
  void initState() {
    super.initState();
    _postDateTime = DateTime.now();
    _textController.addListener(_onTextChanged);
    _loadAdmin();
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadAdmin() async {
    final isAdmin = await RoleService.isAdmin();
    if (mounted) {
      setState(() => _isAdmin = isAdmin);
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    for (final controller in _optionControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  bool get _canPost {
    if (_isSubmitting || _textController.text.trim().isEmpty) return false;
    if (!_pollEnabled) return true;
    return Poll.validateForCreate(
          _optionControllers.map((controller) => controller.text).toList(),
        ) ==
        null;
  }

  bool get _backgroundEligible => PostTextBackground.canApply(
        text: _textController.text,
        imageCount: _images.length,
        hasPoll: _pollEnabled,
      );

  bool get _showBackgroundCanvas =>
      _background != null && _backgroundEligible;

  @override
  Widget build(BuildContext context) {
    // If modal mode, wrap in ClipRRect for rounded corners
    if (widget.isModal) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: _buildContent(context),
      );
    }
    return _buildContent(context);
  }

  Widget _buildContent(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Post'),
        leading: widget.isModal
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        actions: [
          TextButton(
            onPressed: _canPost ? _handleSubmit : null,
            child: Text(
              'Post',
              style: TextStyle(
                color: _canPost ? Colors.white : Colors.white54,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Author info
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundImage: _currentUser?.photoURL != null
                      ? NetworkImage(_currentUser!.photoURL!)
                      : null,
                  child: _currentUser?.photoURL == null
                      ? Text(
                          (_currentUser?.displayName ?? 'U')[0]
                              .toUpperCase(),
                          style: const TextStyle(fontSize: 18),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Text(
                  _currentUser?.displayName ?? 'User',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (_showBackgroundCanvas)
              PostBackgroundCanvas(
                background: _background!,
                text: _textController.text,
                child: TextField(
                  key: const Key('post-text-field'),
                  controller: _textController,
                  textAlign: TextAlign.center,
                  minLines: 3,
                  maxLines: 8,
                  style: TextStyle(
                    color: _background!.preset.foreground,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'What\'s on your mind?',
                    hintStyle: TextStyle(
                      color: _background!.preset.foreground
                          .withValues(alpha: 0.7),
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              )
            else
              MarkdownComposer(
                controller: _textController,
                fieldKey: const Key('post-text-field'),
                labelText: null,
                hint: _pollEnabled
                    ? 'Ask a question...'
                    : 'What\'s on your mind?',
                minLines: 5,
                maxLines: null,
                maxLength: null,
                border: InputBorder.none,
                style: const TextStyle(fontSize: 16),
                textCapitalization: TextCapitalization.sentences,
              ),
            if (_background != null && !_backgroundEligible) ...[
              const SizedBox(height: 8),
              Text(
                'Backgrounds work for short posts up to 120 characters, with no photos or poll.',
                style: TextStyle(fontSize: 12, color: Colors.grey[700]),
              ),
            ],
            const SizedBox(height: 16),

            if (_isAdmin) ...[
              PostDateTimeField(
                value: _postDateTime,
                onChanged: (value) => setState(() => _postDateTime = value),
              ),
              const SizedBox(height: 16),
            ],

            // Gallery, Camera, and Tag buttons in same row
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isUploadingImage ? null : _handlePickImage,
                    icon: const Icon(Icons.photo_library, size: 20),
                    label: const Text('Gallery', style: TextStyle(fontSize: 13)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isUploadingImage ? null : _handleTakePhoto,
                    icon: const Icon(Icons.camera_alt, size: 20),
                    label: const Text('Camera', style: TextStyle(fontSize: 13)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _handleTagMembers,
                    icon: const Icon(Icons.person_add, size: 20),
                    label: Text(
                      _taggedMembers.isEmpty
                          ? 'Tag'
                          : '${_taggedMembers.length}',
                      style: const TextStyle(fontSize: 13),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _togglePoll,
              icon: Icon(_pollEnabled ? Icons.poll : Icons.poll_outlined),
              label: Text(_pollEnabled ? 'Remove poll' : 'Add poll'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
              ),
            ),
            if (_images.length >= 2) ...[
              const SizedBox(height: 12),
              PostLayoutPicker(
                count: _images.length,
                selected: _layout,
                onSelected: (value) => setState(() => _layout = value),
              ),
            ],
            if (_backgroundEligible || _background != null) ...[
              const SizedBox(height: 12),
              PostBackgroundPicker(
                selected: _background,
                enabled: _backgroundEligible || _background != null,
                onSelected: (value) => setState(() => _background = value),
              ),
            ],
            if (_images.isNotEmpty) ...[
              const SizedBox(height: 12),
              PostPhotoStrip(
                images: _images,
                onRemove: (index) {
                  setState(() {
                    _images.removeAt(index);
                    _layout = _layout.resolve(_images.length);
                  });
                },
                onReorder: (oldIndex, newIndex) {
                  setState(() {
                    final item = _images.removeAt(oldIndex);
                    _images.insert(newIndex, item);
                  });
                },
              ),
              const SizedBox(height: 12),
              PostImageCollage(
                images: _images,
                layout: _layout,
              ),
            ],
            if (_pollEnabled) ...[
              const SizedBox(height: 16),
              PollComposer(
                optionControllers: _optionControllers,
                allowMultiple: _allowMultiple,
                allowAddOptions: _allowAddOptions,
                closesAt: _closesAt,
                onAllowMultiple: (value) =>
                    setState(() => _allowMultiple = value),
                onAllowAddOptions: (value) =>
                    setState(() => _allowAddOptions = value),
                onClosesAt: (value) => setState(() => _closesAt = value),
                onAddOption: _addOption,
                onRemoveOption: _removeOption,
                onChanged: () => setState(() {}),
              ),
            ],
            const SizedBox(height: 16),

            // Display tagged members
            if (_taggedMembers.isNotEmpty) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _taggedMembers.map((member) {
                  return Chip(
                    avatar: const Icon(Icons.person, size: 16),
                    label: Text(
                      '${member.name} (${member.studentId})',
                      style: const TextStyle(fontSize: 12),
                    ),
                    deleteIcon: const Icon(Icons.close, size: 16),
                    onDeleted: () {
                      setState(() {
                        _taggedMembers.remove(member);
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ],

            if (_isUploadingImage) ...[
              LinearProgressIndicator(
                value: _uploadProgress <= 0 ? null : _uploadProgress,
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _addImages(List<XFile> files) async {
    if (files.isEmpty) return;
    final incoming = <PostDraftImage>[];
    for (final file in files) {
      incoming.add(PostDraftImage(bytes: await file.readAsBytes()));
    }
    final result = PostImageLayouts.appendCapped(_images, incoming);
    if (!mounted) return;
    setState(() {
      _images
        ..clear()
        ..addAll(result.kept);
      _background = null;
    });
    if (result.overflow > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'You can add up to ${PostImageLayouts.maxImages} photos. ${result.overflow} skipped.',
          ),
        ),
      );
    }
  }

  Future<void> _handlePickImage() async {
    try {
      final picked = await _imagePicker.pickMultiImage(
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
      await _addImages(picked);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _handleTakePhoto() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
      if (pickedFile != null) {
        await _addImages([pickedFile]);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error taking photo: ${e.toString()}')),
        );
      }
    }
  }

  void _togglePoll() {
    setState(() {
      _pollEnabled = !_pollEnabled;
      if (_pollEnabled) {
        _background = null;
        if (_optionControllers.length < 2) {
          while (_optionControllers.length < 2) {
            _optionControllers.add(TextEditingController());
          }
        }
      }
    });
  }

  void _addOption() {
    if (_optionControllers.length >= Poll.maxOptions) return;
    setState(() {
      _optionControllers.add(TextEditingController());
    });
  }

  void _removeOption(int index) {
    if (_optionControllers.length <= Poll.minOptions) return;
    setState(() {
      _optionControllers.removeAt(index).dispose();
    });
  }

  Poll? _buildPoll() {
    if (!_pollEnabled) return null;
    final texts = _optionControllers
        .map((controller) => controller.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();
    final error = Poll.validateForCreate(texts);
    if (error != null) {
      throw StateError(error);
    }
    return Poll(
      allowMultiple: _allowMultiple,
      allowAddOptions: _allowAddOptions,
      closesAt: _closesAt,
      options: [
        for (var i = 0; i < texts.length; i++)
          PollOption(
            id: 'o${DateTime.now().microsecondsSinceEpoch}_$i',
            text: texts[i],
            createdByUid: _currentUser?.uid ?? '',
          ),
      ],
    );
  }

  Future<void> _handleTagMembers() async {
    await showDialog(
      context: context,
      builder: (context) => MemberTagSelector(
        selectedMembers: _taggedMembers,
        onMembersChanged: (members) {
          setState(() {
            _taggedMembers = members;
          });
        },
      ),
    );
  }

  Future<List<String>?> _uploadImages() async {
    if (_images.isEmpty || _currentUser == null) return const [];

    setState(() {
      _isUploadingImage = true;
      _uploadProgress = 0;
    });

    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final urls = <String>[];
      for (var i = 0; i < _images.length; i++) {
        final image = _images[i];
        if (image.url != null) {
          urls.add(image.url!);
        } else {
          urls.add(
            await CloudinaryService.uploadBytes(
              bytes: image.bytes!,
              publicId: CloudinaryService.postPublicId(
                _currentUser.uid,
                timestamp: timestamp,
                index: i,
              ),
              fileName: 'post.jpg',
            ),
          );
        }
        if (mounted) {
          setState(() => _uploadProgress = (i + 1) / _images.length);
        }
      }
      return urls;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error uploading image: ${e.toString()}')),
        );
      }
      return null;
    } finally {
      if (mounted) {
        setState(() => _isUploadingImage = false);
      }
    }
  }

  Future<void> _handleSubmit() async {
    if (_currentUser == null) return;

    final text = _textController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter some text')),
      );
      return;
    }

    Poll? poll;
    try {
      poll = _buildPoll();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Bad state: ', ''))),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final imageUrls = await _uploadImages();
      if (imageUrls == null && mounted) {
        setState(() => _isSubmitting = false);
        return;
      }

      await PostService.createPost(
        text: text,
        imageUrls: imageUrls,
        imageLayout: _layout.resolve(imageUrls?.length ?? 0),
        textBackground: _showBackgroundCanvas ? _background : null,
        authorUid: _currentUser.uid,
        authorName: _currentUser.displayName ?? 'User',
        authorPhotoUrl: _currentUser.photoURL,
        taggedMembers: _taggedMembers,
        createdAt: _isAdmin ? _postDateTime : null,
        poll: poll,
      );

      if (mounted) {
        AppNavigator.finishCompose(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating post: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }
}
