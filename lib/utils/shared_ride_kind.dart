/// SHARED RIDES — tell a FIXED-ROUTE trip apart from a FLEXIBLE shared ride on
/// the tracking screen. The trip-status API carries no route details, so the
/// booking screen that knows them (personal route booking, Corporate route
/// booking) passes them in. Pure and unit-tested.
class SharedRideKind {
  final String title;
  final String? subtitle;
  final bool isFixedRoute;
  const SharedRideKind(this.title, this.subtitle, this.isFixedRoute);
}

SharedRideKind sharedRideKind(
    {String? routeName, String? boardAt, String? getOffAt, bool fixedRoute = false}) {
  String? clean(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();
  final name = clean(routeName);
  if (name == null && !fixedRoute) {
    return const SharedRideKind(
        "Flexible shared ride", "Door to door, shared with riders going your way", false);
  }
  final board = clean(boardAt), off = clean(getOffAt);
  final parts = <String>[
    if (board != null) "Board at $board",
    if (off != null) "get off at $off",
  ];
  final title = name == null ? "Fixed route" : "Fixed route · $name";
  return SharedRideKind(title, parts.isEmpty ? null : parts.join(", "), true);
}
