import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

/// Responsive breakpoints for the app
class ResponsiveBreakpoints {
  static const double mobile = 600;
  static const double tablet = 900;
  static const double desktop = 1200;
}

/// Utility class for responsive layout decisions
class ResponsiveUtils {
  /// Check if the current platform is web AND has desktop-sized screen
  static bool isDesktop(BuildContext context) {
    if (!kIsWeb) return false;
    final width = MediaQuery.of(context).size.width;
    return width >= ResponsiveBreakpoints.tablet;
  }

  /// Check if the current platform is mobile (not web, or web with narrow screen)
  static bool isMobile(BuildContext context) {
    if (!kIsWeb) return true;
    final width = MediaQuery.of(context).size.width;
    return width < ResponsiveBreakpoints.mobile;
  }

  /// Check if the current platform is tablet-sized (web with medium screen)
  static bool isTablet(BuildContext context) {
    if (!kIsWeb) return false;
    final width = MediaQuery.of(context).size.width;
    return width >= ResponsiveBreakpoints.mobile && width < ResponsiveBreakpoints.tablet;
  }

  /// Check if we should use the web layout (NavigationRail instead of BottomNav)
  static bool useWebLayout(BuildContext context) {
    if (!kIsWeb) return false;
    final width = MediaQuery.of(context).size.width;
    return width >= ResponsiveBreakpoints.mobile;
  }

  /// Get the number of grid columns based on screen width
  static int getGridColumns(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width >= ResponsiveBreakpoints.desktop) return 3;
    if (width >= ResponsiveBreakpoints.tablet) return 2;
    return 1;
  }

  /// Get content max width for centered layouts
  static double? getContentMaxWidth(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width >= ResponsiveBreakpoints.desktop) return 1200;
    if (width >= ResponsiveBreakpoints.tablet) return 900;
    return null; // Full width for mobile
  }
}

/// A widget that builds different layouts based on screen size
class ResponsiveBuilder extends StatelessWidget {
  final Widget Function(BuildContext context) mobile;
  final Widget Function(BuildContext context)? tablet;
  final Widget Function(BuildContext context)? desktop;

  const ResponsiveBuilder({
    super.key,
    required this.mobile,
    this.tablet,
    this.desktop,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (kIsWeb && constraints.maxWidth >= ResponsiveBreakpoints.tablet) {
          return desktop?.call(context) ?? tablet?.call(context) ?? mobile(context);
        }
        if (kIsWeb && constraints.maxWidth >= ResponsiveBreakpoints.mobile) {
          return tablet?.call(context) ?? mobile(context);
        }
        return mobile(context);
      },
    );
  }
}
