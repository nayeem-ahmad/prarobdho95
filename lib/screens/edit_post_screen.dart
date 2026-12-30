import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/cloudinary_service.dart';
import '../services/firebase_service.dart';
import '../services/post_service.dart';
import '../services/role_service.dart';
import '../models/poll.dart';
import '../models/post.dart';
import '../models/post_image_layout.dart';
import '../models/post_text_background.dart';
import '../widgets/markdown_composer.dart';
import '../widgets/member_tag_selector.dart';
import '../widgets/post_background_canvas.dart';
import '../widgets/post_background_picker.dart';
import '../widgets/post_date_time_field.dart';
import '../widgets/post_image_collage.dart';
import '../widgets/post_layout_picker.dart';
import '../widgets/post_photo_strip.dart';

class EditPostScreen extends StatefulWidget {
  final Post post;

  const EditPostScreen({super.key, required this.post});

  @override
  State<EditPostScreen> createState() => _EditPostScreenState();
}

class _EditPostScreenState extends State<EditPostScreen> {
  late final TextEditingController _textController;
  final _imagePicker = ImagePicker();
  List<TaggedMember> _taggedMembers = [];
  bool _isSubmitting = false;
  bool _isUploadingImage = false;
  double _uploadProgress = 0;
  bool _isAdmin = false;
  late DateTime _postDateTime;
  Poll? _poll;
  final _addOptionController = TextEditingController();
  late final List<PostDraftImage> _images;
  late PostImageLayout _layout;
  PostTextBackground? _background;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.post.text);
    _textController.addListener(_onTextChanged);
    _taggedMembers = List.from(widget.post.taggedMembers);
    _postDateTime = widget.post.createdAt;
    _poll = widget.post.poll;
    _images = [
      for (final url in widget.post.displayImageUrls) PostDraftImage(url: url),
    ];
    _layout = widget.post.imageLayout;
    _background = widget.post.textBackground;
    _loadAdmin();
  }

  bool get _backgroundEligible => PostTextBackground.canApply(
        text: _textController.text,
        imageCount: _images.length,
        hasPoll: _poll != null,
      );

  bool get _showBackgroundCanvas =>
      _background != null && _backgroundEligible;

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
    _addOptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Post'),
        actions: [
          TextButton(
            onPressed: _isSubmitting || _textController.text.trim().isEmpty
                ? null
                : _handleSubmit,
            child: Text(
              'Save',
              style: TextStyle(
                color: _isSubmitting || _textController.text.trim().isEmpty
                    ? Colors.white54
                    : Colors.white,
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
                Text(
                  widget.post.authorName,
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
                    ),
                  ),
                ),
              )
            else
              MarkdownComposer(
                controller: _textController,
                fieldKey: const Key('post-text-field'),
                labelText: null,
                hint: 'What\'s on your mind?',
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

            if (_poll != null) ...[
              _buildPollEditor(),
              const SizedBox(height: 16),
            ],

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isUploadingImage ? null : _handlePickImage,
                    icon: const Icon(Icons.photo_library, size: 20),
                    label: const Text('Gallery', style: TextStyle(fontSize: 13)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isUploadingImage ? null : _handleTakePhoto,
                    icon: const Icon(Icons.camera_alt, size: 20),
                    label: const Text('Camera', style: TextStyle(fontSize: 13)),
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
                  ),
                ),
              ],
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
              PostImageCollage(images: _images, layout: _layout),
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

            if (_isUploadingImage)
              LinearProgressIndicator(
                value: _uploadProgress <= 0 ? null : _uploadProgress,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPollEditor() {
    final poll = _poll!;
    final hasVotes = poll.voteCount > 0;
    final canAdd = !poll.isClosed() && poll.options.length < Poll.maxOptions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Poll',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        const SizedBox(height: 8),
        for (final option in poll.options)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              '• ${option.text} (${option.voterUids.length})',
              style: const TextStyle(fontSize: 15),
            ),
          ),
        if (canAdd) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _addOptionController,
                  decoration: const InputDecoration(
                    hintText: 'Add an option',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: _addPollOption,
                child: const Text('Add'),
              ),
            ],
          ),
        ],
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Allow multiple answers'),
          value: poll.allowMultiple,
          onChanged: hasVotes
              ? null
              : (value) => setState(
                    () => _poll = poll.copyWith(allowMultiple: value),
                  ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Allow members to add options'),
          value: poll.allowAddOptions,
          onChanged: poll.isClosed()
              ? null
              : (value) => setState(
                    () => _poll = poll.copyWith(allowAddOptions: value),
                  ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: poll.isClosed()
              ? null
              : () async {
                  final now = DateTime.now();
                  final initial = poll.closesAt ?? now.add(const Duration(days: 7));
                  final date = await showDatePicker(
                    context: context,
                    initialDate: initial,
                    firstDate: DateTime(now.year, now.month, now.day),
                    lastDate: DateTime(now.year + 5, 12, 31),
                  );
                  if (date == null || !mounted) return;
                  final time = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.fromDateTime(initial),
                  );
                  if (time == null) return;
                  setState(() {
                    _poll = poll.copyWith(
                      closesAt: PostDateTimeField.combineDateAndTime(date, time),
                    );
                  });
                },
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: 'Voting closes (optional)',
              border: const OutlineInputBorder(),
              suffixIcon: poll.closesAt == null
                  ? const Icon(Icons.event)
                  : IconButton(
                      tooltip: 'Clear close time',
                      icon: const Icon(Icons.clear),
                      onPressed: poll.isClosed()
                          ? null
                          : () => setState(
                                () => _poll = poll.copyWith(clearClosesAt: true),
                              ),
                    ),
            ),
            child: Text(
              poll.closesAt == null
                  ? 'No close time'
                  : PostDateTimeField.formatValue(poll.closesAt!),
            ),
          ),
        ),
        if (!poll.isClosed())
          TextButton(
            onPressed: () => setState(() => _poll = poll.close()),
            child: const Text('Close poll'),
          ),
        if (poll.isClosed())
          Text(
            'Voting closed',
            style: TextStyle(color: Colors.grey[700]),
          ),
      ],
    );
  }

  void _addPollOption() {
    final poll = _poll;
    if (poll == null) return;
    try {
      setState(() {
        _poll = poll.addOption(
          uid: widget.post.authorUid,
          text: _addOptionController.text,
          id: Poll.newOptionId(),
          authorOverride: true,
        );
        _addOptionController.clear();
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Bad state: ', ''))),
      );
    }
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

  Future<List<String>?> _uploadImages() async {
    final user = FirebaseService.currentUser;
    if (_images.isEmpty) return const [];
    if (user == null) return null;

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
                user.uid,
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

  Future<void> _handleSubmit() async {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter some text')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // Update post
      final imageUrls = await _uploadImages();
      if (imageUrls == null && mounted) {
        setState(() => _isSubmitting = false);
        return;
      }

      await PostService.updatePost(
        postId: widget.post.id,
        text: text,
        taggedMembers: _taggedMembers,
        createdAt: _isAdmin ? _postDateTime : null,
        poll: _poll,
        imageUrls: imageUrls,
        imageLayout: _layout.resolve(imageUrls?.length ?? 0),
        textBackground: _showBackgroundCanvas ? _background : null,
        clearTextBackground: !_showBackgroundCanvas,
      );

      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate success
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Post updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating post: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }
}
