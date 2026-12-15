import 'package:flutter/material.dart';

import '../models/home_content.dart';
import '../theme/app_theme.dart';

class HomeSectionsView extends StatelessWidget {
  static const feedHeading = 'Latest from the batch';

  final List<HomeSection> sections;
  final String? greetingName;
  final String? heading;

  const HomeSectionsView({
    super.key,
    required this.sections,
    this.greetingName,
    this.heading,
  });

  List<Widget> slivers(BuildContext context) {
    final greeting = greetingName?.trim();
    final visible = _visible(sections);
    final headingText = heading?.trim();

    return [
      SliverToBoxAdapter(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (greeting != null && greeting.isNotEmpty) ...[
                    Text(
                      'Welcome back, $greeting',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryColor,
                          ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  for (var i = 0; i < visible.length; i++) ...[
                    if (i > 0) const SizedBox(height: 16),
                    _sectionFor(visible[i]),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      if (headingText != null && headingText.isNotEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: Text(
              headingText,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryColor,
                  ),
            ),
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.primaryLighter,
      child: CustomScrollView(slivers: slivers(context)),
    );
  }

  List<HomeSection> _visible(List<HomeSection> all) => all
      .where((section) => section.visible && section.type != null)
      .toList();

  Widget _sectionFor(HomeSection section) {
    switch (section.type) {
      case HomeSectionType.welcome:
        return _WelcomeSection(section: section);
      case HomeSectionType.event:
        return _EventSection(section: section);
      case HomeSectionType.news:
        return _NewsSection(section: section);
      case HomeSectionType.text:
        return _TextSection(section: section);
      case HomeSectionType.image:
        return _ImageSection(section: section);
      case null:
        return const SizedBox.shrink();
    }
  }
}

class _WelcomeSection extends StatelessWidget {
  final HomeSection section;

  const _WelcomeSection({required this.section});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.primaryColor,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_hasImage(section.imageUrl))
            _NetworkImage(url: section.imageUrl!, height: 200),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (section.headline != null)
                  Text(
                    section.headline!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                if (section.subtitle != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    section.subtitle!,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (section.body != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    section.body!,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 16,
                      height: 1.45,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EventSection extends StatelessWidget {
  final HomeSection section;

  const _EventSection({required this.section});

  @override
  Widget build(BuildContext context) {
    final dateLabel = section.date != null ? formatHomeDate(section.date!) : null;
    return _ContentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _SectionChip(label: 'Upcoming', icon: Icons.event),
              const Spacer(),
              if (dateLabel != null)
                Text(
                  dateLabel,
                  style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          if (_hasImage(section.imageUrl)) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: _NetworkImage(url: section.imageUrl!, height: 160),
            ),
          ],
          if (section.title != null) ...[
            const SizedBox(height: 14),
            Text(
              section.title!,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1C1917),
              ),
            ),
          ],
          if (section.location != null || section.time != null) ...[
            const SizedBox(height: 8),
            Text(
              [
                if (section.time != null) section.time,
                if (section.location != null) section.location,
              ].join(' · '),
              style: TextStyle(
                color: Colors.brown.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          if (section.body != null) ...[
            const SizedBox(height: 10),
            Text(
              section.body!,
              style: const TextStyle(fontSize: 15, height: 1.45),
            ),
          ],
        ],
      ),
    );
  }
}

class _NewsSection extends StatelessWidget {
  final HomeSection section;

  const _NewsSection({required this.section});

  @override
  Widget build(BuildContext context) {
    final dateLabel = section.date != null ? formatHomeDate(section.date!) : null;
    return _ContentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _SectionChip(label: 'News', icon: Icons.newspaper),
              const Spacer(),
              if (dateLabel != null)
                Text(
                  dateLabel,
                  style: TextStyle(
                    color: Colors.brown.shade500,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          if (_hasImage(section.imageUrl)) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: _NetworkImage(url: section.imageUrl!, height: 160),
            ),
          ],
          if (section.title != null) ...[
            const SizedBox(height: 14),
            Text(
              section.title!,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1C1917),
              ),
            ),
          ],
          if (section.body != null) ...[
            const SizedBox(height: 10),
            Text(
              section.body!,
              style: const TextStyle(fontSize: 15, height: 1.45),
            ),
          ],
        ],
      ),
    );
  }
}

class _TextSection extends StatelessWidget {
  final HomeSection section;

  const _TextSection({required this.section});

  @override
  Widget build(BuildContext context) {
    return _ContentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionChip(label: 'A note', icon: Icons.menu_book_outlined),
          if (section.title != null) ...[
            const SizedBox(height: 14),
            Text(
              section.title!,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1C1917),
              ),
            ),
          ],
          if (section.body != null) ...[
            const SizedBox(height: 10),
            Text(
              section.body!,
              style: const TextStyle(fontSize: 15, height: 1.5),
            ),
          ],
        ],
      ),
    );
  }
}

class _ImageSection extends StatelessWidget {
  final HomeSection section;

  const _ImageSection({required this.section});

  @override
  Widget build(BuildContext context) {
    return _ContentCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_hasImage(section.imageUrl))
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: _NetworkImage(url: section.imageUrl!, height: 220),
            ),
          if (section.caption != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Text(
                section.caption!,
                style: TextStyle(
                  color: Colors.brown.shade700,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ContentCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const _ContentCard({required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 0,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primaryLight),
        ),
        padding: padding ?? const EdgeInsets.all(18),
        child: child,
      ),
    );
  }
}

class _SectionChip extends StatelessWidget {
  final String label;
  final IconData icon;

  const _SectionChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.primaryLight,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppTheme.primaryColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.primaryColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _NetworkImage extends StatelessWidget {
  final String url;
  final double height;

  const _NetworkImage({required this.url, required this.height});

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stack) => Container(
        height: height,
        color: AppTheme.primaryLight,
        alignment: Alignment.center,
        child: const Icon(Icons.image_outlined, color: AppTheme.primaryColor),
      ),
    );
  }
}

bool _hasImage(String? url) => url != null && url.trim().isNotEmpty;
