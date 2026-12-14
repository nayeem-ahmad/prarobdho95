import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/membership_access.dart';
import '../models/post.dart';

/// Widget to select members to tag in a post
class MemberTagSelector extends StatefulWidget {
  final List<TaggedMember> selectedMembers;
  final Function(List<TaggedMember>) onMembersChanged;

  const MemberTagSelector({
    super.key,
    required this.selectedMembers,
    required this.onMembersChanged,
  });

  @override
  State<MemberTagSelector> createState() => _MemberTagSelectorState();
}

class _MemberTagSelectorState extends State<MemberTagSelector> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<TaggedMember> _selectedMembers = [];

  @override
  void initState() {
    super.initState();
    _selectedMembers = List.from(widget.selectedMembers);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Tag Members',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search by name or student ID...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value.toLowerCase();
                  });
                },
              ),
            ),

            // Selected members chips
            if (_selectedMembers.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                width: double.infinity,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _selectedMembers.map((member) {
                    return Chip(
                      label: Text('${member.name} (${member.studentId})'),
                      deleteIcon: const Icon(Icons.close, size: 18),
                      onDeleted: () {
                        setState(() {
                          _selectedMembers.remove(member);
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
            if (_selectedMembers.isNotEmpty) const SizedBox(height: 8),

            const Divider(height: 1),

            // Members list
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .orderBy('displayName')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Text('Error: ${snapshot.error}'),
                    );
                  }

                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final allMembers = snapshot.data!.docs;
                  
                  // Filter members based on search query
                  final filteredMembers = allMembers.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    if (!MembershipAccess.isVisibleInDirectory(data)) {
                      return false;
                    }
                    final name = (data['displayName'] ?? '').toString().toLowerCase();
                    final studentId = (data['studentId'] ?? '').toString().toLowerCase();
                    
                    return _searchQuery.isEmpty ||
                        name.contains(_searchQuery) ||
                        studentId.contains(_searchQuery);
                  }).toList();

                  if (filteredMembers.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No members found'),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: filteredMembers.length,
                    itemBuilder: (context, index) {
                      final doc = filteredMembers[index];
                      final data = doc.data() as Map<String, dynamic>;
                      final name = data['displayName'] ?? 'No Name';
                      final studentId = data['studentId'] ?? '';
                      final photoUrl = data['photoUrl'];
                      
                      final member = TaggedMember(
                        uid: doc.id,
                        name: name,
                        studentId: studentId,
                      );

                      final isSelected = _selectedMembers.any((m) => m.uid == doc.id);

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundImage: photoUrl != null
                              ? NetworkImage(photoUrl)
                              : null,
                          child: photoUrl == null
                              ? Text(
                                  name[0].toUpperCase(),
                                  style: const TextStyle(fontSize: 18),
                                )
                              : null,
                        ),
                        title: Text(name),
                        subtitle: studentId.isNotEmpty
                            ? Text('ID: $studentId')
                            : null,
                        trailing: Checkbox(
                          value: isSelected,
                          onChanged: (bool? value) {
                            setState(() {
                              if (value == true) {
                                _selectedMembers.add(member);
                              } else {
                                _selectedMembers.removeWhere((m) => m.uid == doc.id);
                              }
                            });
                          },
                        ),
                        onTap: () {
                          setState(() {
                            if (isSelected) {
                              _selectedMembers.removeWhere((m) => m.uid == doc.id);
                            } else {
                              _selectedMembers.add(member);
                            }
                          });
                        },
                      );
                    },
                  );
                },
              ),
            ),

            const Divider(height: 1),

            // Action buttons
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      widget.onMembersChanged(_selectedMembers);
                      Navigator.pop(context);
                    },
                    child: Text('Done (${_selectedMembers.length})'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
