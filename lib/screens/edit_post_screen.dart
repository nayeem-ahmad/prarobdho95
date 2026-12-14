import 'package:flutter/material.dart';
import '../services/post_service.dart';
import '../services/role_service.dart';
import '../models/post.dart';
import '../widgets/member_tag_selector.dart';
import '../widgets/post_date_time_field.dart';

class EditPostScreen extends StatefulWidget {
  final Post post;

  const EditPostScreen({super.key, required this.post});

  @override
  State<EditPostScreen> createState() => _EditPostScreenState();
}

class _EditPostScreenState extends State<EditPostScreen> {
  late final TextEditingController _textController;
  List<TaggedMember> _taggedMembers = [];
  bool _isSubmitting = false;
  bool _isAdmin = false;
  late DateTime _postDateTime;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.post.text);
    _taggedMembers = List.from(widget.post.taggedMembers);
    _postDateTime = widget.post.createdAt;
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

            // Tag members button
            OutlinedButton.icon(
              onPressed: _handleTagMembers,
              icon: const Icon(Icons.person_add, size: 20),
              label: Text(
                _taggedMembers.isEmpty
                    ? 'Tag Members'
                    : 'Tagged (${_taggedMembers.length})',
                style: const TextStyle(fontSize: 13),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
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

            // Post image (if exists) - display only, cannot be changed
            if (widget.post.imageUrl != null) ...[
              Text(
                'Image (cannot be changed)',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  widget.post.imageUrl!,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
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
      await PostService.updatePost(
        postId: widget.post.id,
        text: text,
        taggedMembers: _taggedMembers,
        createdAt: _isAdmin ? _postDateTime : null,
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
