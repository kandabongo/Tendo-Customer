import 'package:flutter/material.dart';
import 'package:fuodz/constants/app_strings.dart';
import 'package:fuodz/extensions/context.dart';
import 'package:fuodz/models/shared_route.dart';
import 'package:fuodz/requests/shared_ride.request.dart';
import 'package:fuodz/view_models/taxi.vm.dart';
import 'package:fuodz/views/pages/taxi/shared/shared_route_details.page.dart';
import 'package:fuodz/views/pages/taxi/shared/shared_routes.page.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// ROUTE-BASED SHARED RIDES — one simple place to find a fixed route.
///
/// Shown inside the Shared Ride section once pickup and destination are set.
/// It asks the backend which active routes have a stop near BOTH points
/// (POST /taxi/shared/routes/search) and, when one matches, offers it as a
/// one-tap "Book this route" card with the stops already chosen. Nothing is
/// shown when no route matches, so the normal shared flow is unchanged.
/// A small "See all fixed routes" link stays available for browsing.
class SharedRouteSuggestion extends StatefulWidget {
  const SharedRouteSuggestion(this.vm, {Key? key}) : super(key: key);
  final TaxiViewModel vm;

  @override
  State<SharedRouteSuggestion> createState() => _SharedRouteSuggestionState();
}

class _SharedRouteSuggestionState extends State<SharedRouteSuggestion> {
  String? _searchedKey;
  bool _loading = false;
  bool _routesOn = false;
  List<SharedRoute> _matches = [];

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    if (!vm.isSharedMode) return const SizedBox.shrink();
    final key = routeSearchKey(
      vm.pickupLocation?.latitude,
      vm.pickupLocation?.longitude,
      vm.dropoffLocation?.latitude,
      vm.dropoffLocation?.longitude,
    );
    if (key != null && key != _searchedKey) {
      _searchedKey = key;
      WidgetsBinding.instance.addPostFrameCallback((_) => _search(vm));
    }
    if (_loading || !_routesOn) return const SizedBox.shrink();

    final color = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...visibleSuggestions(_matches).map((r) => _card(context, r, color)),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => context.push((_) => const SharedRoutesPage()),
              icon: Icon(Icons.alt_route_rounded, size: 16, color: color),
              label: Text("See all fixed routes".tr(),
                  style: TextStyle(color: color, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, SharedRoute r, Color color) {
    final fare = r.searchEstimatedFare ?? r.estimatedFare;
    final board = r.suggestedPickupStop?.name ?? "";
    final alight = r.suggestedDropoffStop?.name ?? "";
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.alt_route_rounded, size: 18, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Text("${'Fixed route'.tr()} · ${r.name}",
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            Text("${AppStrings.currencySymbol}${fare.toStringAsFixed(2)}",
                style: TextStyle(fontWeight: FontWeight.w800, color: color)),
          ]),
          const SizedBox(height: 6),
          if (board.isNotEmpty) Text("${'Board at'.tr()}: $board"),
          if (alight.isNotEmpty) Text("${'Get off at'.tr()}: $alight"),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
              ),
              onPressed: () => context.push(
                (_) => SharedRouteDetailsPage(
                  routeId: r.id,
                  initialPickupStopId: r.suggestedPickupStop?.id,
                  initialDropoffStopId: r.suggestedDropoffStop?.id,
                ),
              ),
              child: Text("Book this route".tr()),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _search(TaxiViewModel vm) async {
    final p = vm.pickupLocation, d = vm.dropoffLocation;
    if (p?.latitude == null || d?.latitude == null) return;
    setState(() => _loading = true);
    final request = SharedRideRequest();
    var on = false;
    var found = <SharedRoute>[];
    try {
      on = await request.routesEnabled();
      if (on) {
        found = await request.searchRoutes(
          pickupLat: p!.latitude!,
          pickupLng: p.longitude!,
          destinationLat: d!.latitude!,
          destinationLng: d.longitude!,
        );
      }
    } catch (_) {
      // Suggestion only: any failure simply shows nothing.
    }
    if (!mounted) return;
    setState(() {
      _routesOn = on;
      _matches = found;
      _loading = false;
    });
  }
}

/// Re-search only when pickup/destination actually move (~10 m precision).
String? routeSearchKey(double? pLat, double? pLng, double? dLat, double? dLng) {
  if (pLat == null || pLng == null || dLat == null || dLng == null) return null;
  String f(double v) => v.toStringAsFixed(4);
  return "${f(pLat)},${f(pLng)}>${f(dLat)},${f(dLng)}";
}

/// At most two suggestions, bookable ones with both stops first, cheapest first.
List<SharedRoute> visibleSuggestions(List<SharedRoute> routes) {
  final usable = routes
      .where((r) => r.suggestedPickupStop != null && r.suggestedDropoffStop != null)
      .toList();
  usable.sort((a, b) {
    if (a.bookable != b.bookable) return a.bookable ? -1 : 1;
    final fa = a.searchEstimatedFare ?? a.estimatedFare;
    final fb = b.searchEstimatedFare ?? b.estimatedFare;
    return fa.compareTo(fb);
  });
  return usable.take(2).toList();
}
