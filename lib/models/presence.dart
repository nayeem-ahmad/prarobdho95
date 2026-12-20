class Presence {
  static const heartbeat = Duration(seconds: 10);
  static const freshWindow = Duration(seconds: 25);

  static bool isFresh(DateTime? lastSeen, DateTime now) {
    if (lastSeen == null) return false;
    return now.difference(lastSeen) <= freshWindow;
  }
}
