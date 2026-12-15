class HomeFeedLayout {
  static const double sideColumnWidth = 320;
  static const double twoColumnMinWindowWidth = 1400;

  static int feedColumnsForWindow(double width) {
    return width >= twoColumnMinWindowWidth ? 2 : 1;
  }
}
