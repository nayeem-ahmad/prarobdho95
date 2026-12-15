import '../models/app_settings.dart';

class HomeFeedLayout {
  static const double sideColumnWidth = 320;
  static const double twoColumnMinWindowWidth = 1400;

  static int feedColumnsForWindow(
    double width, {
    AppSettings settings = AppSettings.defaults,
  }) {
    var columns = 1;
    if (width >= settings.twoColumnMinWindowWidth) {
      columns = 2;
    }
    if (settings.maxFeedColumns >= 3 &&
        width >= settings.threeColumnMinWindowWidth) {
      columns = 3;
    }
    if (columns > settings.maxFeedColumns) {
      columns = settings.maxFeedColumns;
    }
    if (columns < 1) return 1;
    return columns;
  }
}
