import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/cloudinary_service.dart';
import '../services/post_service.dart';
import '../services/firebase_service.dart';
import '../services/role_service.dart';
import '../models/post.dart';
import '../widgets/member_tag_selector.dart';
import '../widgets/post_date_time_field.dart';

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
  
  Uint8List? _selectedImageBytes;
  bool _isSubmitting = false;
  bool _isUploadingImage = false;
  bool _isAdmin = false;
  List<TaggedMember> _taggedMembers = [];
  late DateTime _postDateTime;

  @override
  void initState() {
    super.initState();
    _postDateTime = DateTime.now();
    _loadAdmin();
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
    super.dispose();
  }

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
            onPressed: _isSubmitting || _textController.text.trim().isEmpty
                ? null
                : _handleSubmit,
            child: Text(
              'Post',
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

            // Text input
            TextField(
              controller: _textController,
              decoration: const InputDecoration(
                hintText: 'What\'s on your mind?',
                border: InputBorder.none,
              ),
              maxLines: null,
              minLines: 5,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(fontSize: 16),
              onChanged: (_) => setState(() {}),
            ),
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

            // Selected image preview
            if (_selectedImageBytes != null) ...[
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      _selectedImageBytes!,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: CircleAvatar(
                      backgroundColor: Colors.black54,
                      radius: 16,
                      child: IconButton(
                        icon: const Icon(
                          Icons.close,
                          size: 16,
                          color: Colors.white,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          setState(() {
                            _selectedImageBytes = null;
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],

            // Upload progress
            if (_isUploadingImage)
              const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }

  Future<void> _handlePickImage() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        setState(() {
          _selectedImageBytes = bytes;
        });
      }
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
        final bytes = await pickedFile.readAsBytes();
        setState(() {
          _selectedImageBytes = bytes;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error taking photo: ${e.toString()}')),
        );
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

  Future<String?> _uploadImage() async {
    if (_selectedImageBytes == null || _currentUser == null) return null;

    setState(() => _isUploadingImage = true);

    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      return await CloudinaryService.uploadBytes(
        bytes: _selectedImageBytes!,
        publicId: 'posts/${_currentUser.uid}_$timestamp',
        fileName: 'post.jpg',
      );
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

    setState(() => _isSubmitting = true);

    try {
      // Upload image if selected
      String? imageUrl;
      if (_selectedImageBytes != null) {
        imageUrl = await _uploadImage();
        if (imageUrl == null && mounted) {
          // Image upload failed
          setState(() => _isSubmitting = false);
          return;
        }
      }

      // Create post
      await PostService.createPost(
        text: text,
        imageUrl: imageUrl,
        authorUid: _currentUser.uid,
        authorName: _currentUser.displayName ?? 'User',
        authorPhotoUrl: _currentUser.photoURL,
        taggedMembers: _taggedMembers,
        createdAt: _isAdmin ? _postDateTime : null,
      );

      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate success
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
