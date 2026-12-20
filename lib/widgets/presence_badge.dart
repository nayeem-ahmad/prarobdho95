import 'package:flutter/material.dart';

class PresenceBadge extends StatelessWidget {
  const PresenceBadge({
    super.key,
    required this.child,
    required this.online,
  });

  final Widget child;
  final bool online;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        if (online)
          Positioned(
            right: 0,
            bottom: 0,
            child: Tooltip(
              message: 'Available',
              child: Container(
                key: const Key('presence-dot'),
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: const Color(0xFF16A34A),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
