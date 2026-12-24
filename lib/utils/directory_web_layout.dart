/// Layout rules for the web Directory master-detail pane.
class DirectoryWebLayout {
  static const int listFlex = 7;
  static const int detailFlex = 3;
  static const double splitMinWidth = 900;

  /// Split table and details only when the Directory pane itself is wide
  /// enough. Window width includes the nav rail, so callers must pass the
  /// pane constraints, not [MediaQuery] size.
  static bool useMasterDetail(double paneWidth) => paneWidth >= splitMinWidth;
}
