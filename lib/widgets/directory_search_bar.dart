import 'package:flutter/material.dart';

/// Search field plus Filters control used on Directory (web table and mobile list).
class DirectorySearchBar extends StatelessWidget {
  const DirectorySearchBar({
    super.key,
    required this.controller,
    required this.searchQuery,
    required this.hasActiveFilters,
    required this.onQueryChanged,
    required this.onClearQuery,
    required this.onToggleFilters,
    this.trailing,
  });

  final TextEditingController controller;
  final String searchQuery;
  final bool hasActiveFilters;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClearQuery;
  final VoidCallback onToggleFilters;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: const Key('directory-search-field'),
              controller: controller,
              decoration: InputDecoration(
                hintText: 'Search by name, ID, email, or phone...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: onClearQuery,
                      )
                    : null,
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onChanged: onQueryChanged,
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: hasActiveFilters
                  ? Colors.blue.shade50
                  : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: hasActiveFilters
                  ? Border.all(color: Colors.blue.shade300)
                  : null,
            ),
            child: IconButton(
              key: const Key('directory-filters-button'),
              icon: Badge(
                isLabelVisible: hasActiveFilters,
                child: Icon(
                  Icons.filter_list,
                  size: 22,
                  color: hasActiveFilters
                      ? Colors.blue.shade700
                      : Colors.grey.shade700,
                ),
              ),
              onPressed: onToggleFilters,
              tooltip: 'Filters',
            ),
          ),
        ],
      ),
    );
  }
}
