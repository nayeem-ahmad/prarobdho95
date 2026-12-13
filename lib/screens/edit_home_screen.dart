import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/home_content.dart';
import '../services/firebase_service.dart';
import '../services/home_content_service.dart';
import '../services/role_service.dart';
import '../theme/app_theme.dart';
import '../utils/file_bytes_loader.dart';

class EditHomeScreen extends StatefulWidget {
  const EditHomeScreen({super.key});

  @override
  State<EditHomeScreen> createState() => _EditHomeScreenState();
}

class _EditHomeScreenState extends State<EditHomeScreen> {
  bool _isLoadingRole = true;
  bool _isAuthorized = false;
  bool _dirty = false;
  bool _saving = false;
  HomePageContent? _draft;
  String? _loadedFingerprint;

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final user = FirebaseService.currentUser;
    if (user == null) {
      setState(() {
        _isLoadingRole = false;
        _isAuthorized = false;
      });
      return;
    }
    final allowed = await RoleService.isAdmin();
    if (!mounted) return;
    setState(() {
      _isAuthorized = allowed;
      _isLoadingRole = false;
    });
  }

  void _acceptRemote(HomePageContent remote) {
    final fingerprint = remote.sections.map((s) => s.id).join(',');
    if (_dirty && _draft != null) {
      return;
    }
    if (_loadedFingerprint == fingerprint && _draft != null) {
      return;
    }
    setState(() {
      _draft = remote;
      _loadedFingerprint = fingerprint;
    });
  }

  Future<void> _save() async {
    final draft = _draft;
    if (draft == null) return;
    setState(() => _saving = true);
    try {
      await HomeContentService.save(draft);
      if (!mounted) return;
      setState(() {
        _dirty = false;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Home page saved.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save Home: $error')),
      );
    }
  }

  void _mutate(HomePageContent Function(HomePageContent page) update) {
    final draft = _draft;
    if (draft == null) return;
    setState(() {
      _draft = update(draft);
      _dirty = true;
    });
  }

  Future<void> _addSection() async {
    final type = await showModalBottomSheet<HomeSectionType>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(
                title: Text('Add a section'),
                subtitle: Text('Choose a ready-made piece'),
              ),
              for (final type in HomeSectionType.values)
                ListTile(
                  leading: Icon(_iconFor(type), color: AppTheme.primaryColor),
                  title: Text(_labelFor(type)),
                  onTap: () => Navigator.pop(context, type),
                ),
            ],
          ),
        );
      },
    );
    if (type == null) return;
    _mutate((page) => page.insertSection(page.sections.length, HomePageContent.blankSection(type)));
  }

  Future<void> _editAt(int index) async {
    final current = _draft?.sections[index];
    if (current == null) return;
    final edited = await showDialog<HomeSection>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _HomeSectionEditorDialog(section: current),
    );
    if (edited == null) return;
    _mutate((page) => page.replaceSection(index, edited));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingRole) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!_isAuthorized) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Edit Home'),
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('You do not have permission to edit Home.'),
          ),
        ),
      );
    }

    return StreamBuilder<HomePageContent>(
      stream: HomeContentService.watch(),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _acceptRemote(snapshot.data!);
          });
        }

        final draft = _draft;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Edit Home'),
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
            actions: [
              TextButton(
                onPressed: (_dirty && !_saving) ? _save : null,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Save',
                        style: TextStyle(
                          color: _dirty ? Colors.white : Colors.white54,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _addSection,
            icon: const Icon(Icons.add),
            label: const Text('Add section'),
          ),
          body: draft == null
              ? const Center(child: CircularProgressIndicator())
              : draft.sections.isEmpty
                  ? const Center(
                      child: Text('Add a Welcome, Event, News, Text, or Image.'),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                      itemCount: draft.sections.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final section = draft.sections[index];
                        return _SectionTile(
                          section: section,
                          canMoveUp: index > 0,
                          canMoveDown: index < draft.sections.length - 1,
                          onEdit: () => _editAt(index),
                          onDelete: () => _mutate((page) => page.removeSectionAt(index)),
                          onMoveUp: () =>
                              _mutate((page) => page.moveSection(index, index - 1)),
                          onMoveDown: () =>
                              _mutate((page) => page.moveSection(index, index + 1)),
                          onToggleVisible: (visible) => _mutate(
                            (page) => page.replaceSection(
                              index,
                              section.copyWith(visible: visible),
                            ),
                          ),
                        );
                      },
                    ),
        );
      },
    );
  }
}

class _SectionTile extends StatelessWidget {
  final HomeSection section;
  final bool canMoveUp;
  final bool canMoveDown;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final ValueChanged<bool> onToggleVisible;

  const _SectionTile({
    required this.section,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onEdit,
    required this.onDelete,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onToggleVisible,
  });

  @override
  Widget build(BuildContext context) {
    final title = section.title ??
        section.headline ??
        section.caption ??
        _labelFor(section.type);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: ListTile(
        leading: Icon(_iconFor(section.type), color: AppTheme.primaryColor),
        title: Text(title),
        subtitle: Text(
          section.visible ? _labelFor(section.type) : '${_labelFor(section.type)} · hidden',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(value: section.visible, onChanged: onToggleVisible),
            IconButton(
              tooltip: 'Edit',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                switch (value) {
                  case 'up':
                    onMoveUp();
                  case 'down':
                    onMoveDown();
                  case 'delete':
                    onDelete();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'up',
                  enabled: canMoveUp,
                  child: const Text('Move up'),
                ),
                PopupMenuItem(
                  value: 'down',
                  enabled: canMoveDown,
                  child: const Text('Move down'),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('Remove'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeSectionEditorDialog extends StatefulWidget {
  final HomeSection section;

  const _HomeSectionEditorDialog({required this.section});

  @override
  State<_HomeSectionEditorDialog> createState() =>
      _HomeSectionEditorDialogState();
}

class _HomeSectionEditorDialogState extends State<_HomeSectionEditorDialog> {
  late final TextEditingController _headline;
  late final TextEditingController _subtitle;
  late final TextEditingController _title;
  late final TextEditingController _body;
  late final TextEditingController _caption;
  late final TextEditingController _time;
  late final TextEditingController _location;
  late final TextEditingController _imageUrl;
  DateTime? _date;
  bool _uploading = false;

  HomeSectionType? get _type => widget.section.type;

  @override
  void initState() {
    super.initState();
    _headline = TextEditingController(text: widget.section.headline ?? '');
    _subtitle = TextEditingController(text: widget.section.subtitle ?? '');
    _title = TextEditingController(text: widget.section.title ?? '');
    _body = TextEditingController(text: widget.section.body ?? '');
    _caption = TextEditingController(text: widget.section.caption ?? '');
    _time = TextEditingController(text: widget.section.time ?? '');
    _location = TextEditingController(text: widget.section.location ?? '');
    _imageUrl = TextEditingController(text: widget.section.imageUrl ?? '');
    _date = widget.section.date;
  }

  @override
  void dispose() {
    _headline.dispose();
    _subtitle.dispose();
    _title.dispose();
    _body.dispose();
    _caption.dispose();
    _time.dispose();
    _location.dispose();
    _imageUrl.dispose();
    super.dispose();
  }

  String? _opt(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  HomeSection _buildResult() {
    return HomeSection(
      id: widget.section.id,
      wireType: widget.section.wireType,
      type: widget.section.type,
      visible: widget.section.visible,
      headline: _opt(_headline),
      subtitle: _opt(_subtitle),
      title: _opt(_title),
      body: _opt(_body),
      caption: _opt(_caption),
      time: _opt(_time),
      location: _opt(_location),
      imageUrl: _opt(_imageUrl),
      date: _date,
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(1995),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() => _date = picked);
  }

  Future<void> _uploadImage() async {
    setState(() => _uploading = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowMultiple: false,
        withData: true,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      );
      if (result == null || result.files.isEmpty) {
        setState(() => _uploading = false);
        return;
      }
      final file = result.files.single;
      final bytes = await loadFileBytes(file);
      if (bytes == null) {
        setState(() => _uploading = false);
        return;
      }
      final url = await FirebaseService.uploadHomeImage(
        data: bytes,
        fileName: file.name,
      );
      if (!mounted) return;
      setState(() {
        if (url != null) {
          _imageUrl.text = url;
        }
        _uploading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Edit ${_labelFor(_type)}'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_type == HomeSectionType.welcome) ...[
                TextField(
                  controller: _headline,
                  decoration: const InputDecoration(labelText: 'Headline'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _subtitle,
                  decoration: const InputDecoration(labelText: 'Subtitle'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _body,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Body'),
                ),
              ],
              if (_type == HomeSectionType.event ||
                  _type == HomeSectionType.news ||
                  _type == HomeSectionType.text) ...[
                TextField(
                  controller: _title,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 12),
              ],
              if (_type == HomeSectionType.event ||
                  _type == HomeSectionType.news) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    _date == null ? 'Date' : formatHomeDate(_date!),
                  ),
                  trailing: TextButton(
                    onPressed: _pickDate,
                    child: const Text('Choose'),
                  ),
                ),
              ],
              if (_type == HomeSectionType.event) ...[
                TextField(
                  controller: _time,
                  decoration: const InputDecoration(labelText: 'Time'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _location,
                  decoration: const InputDecoration(labelText: 'Location'),
                ),
                const SizedBox(height: 12),
              ],
              if (_type == HomeSectionType.event ||
                  _type == HomeSectionType.news ||
                  _type == HomeSectionType.text) ...[
                TextField(
                  controller: _body,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Body'),
                ),
                const SizedBox(height: 12),
              ],
              if (_type == HomeSectionType.image) ...[
                TextField(
                  controller: _caption,
                  decoration: const InputDecoration(labelText: 'Caption'),
                ),
                const SizedBox(height: 12),
              ],
              if (_type != HomeSectionType.text) ...[
                TextField(
                  controller: _imageUrl,
                  decoration: InputDecoration(
                    labelText: 'Image URL',
                    suffixIcon: _uploading
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : IconButton(
                            tooltip: 'Upload image',
                            onPressed: _uploadImage,
                            icon: const Icon(Icons.upload),
                          ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _buildResult()),
          child: const Text('Done'),
        ),
      ],
    );
  }
}

IconData _iconFor(HomeSectionType? type) {
  switch (type) {
    case HomeSectionType.welcome:
      return Icons.waving_hand;
    case HomeSectionType.event:
      return Icons.event;
    case HomeSectionType.news:
      return Icons.newspaper;
    case HomeSectionType.text:
      return Icons.notes;
    case HomeSectionType.image:
      return Icons.image_outlined;
    case null:
      return Icons.extension;
  }
}

String _labelFor(HomeSectionType? type) {
  switch (type) {
    case HomeSectionType.welcome:
      return 'Welcome';
    case HomeSectionType.event:
      return 'Event';
    case HomeSectionType.news:
      return 'News';
    case HomeSectionType.text:
      return 'Text';
    case HomeSectionType.image:
      return 'Image';
    case null:
      return 'Section';
  }
}
