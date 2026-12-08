import 'package:flutter/material.dart';
import 'package:fuodz/extensions/context.dart';
import 'package:fuodz/models/shared_route.dart';
import 'package:fuodz/requests/shared_ride.request.dart';
import 'package:fuodz/view_models/base.view_model.dart';
import 'package:fuodz/views/pages/taxi/shared/shared_route_details.page.dart';

/// ROUTE-BASED SHARED RIDES — customer discovery view model. Loads the
/// admin-published routes and honours the server feature flag: when routes are
/// disabled the backend returns {routesEnabled:false, routes:[]}, so the list is
/// simply empty and the UI shows a "not available" state. The backend decides
/// availability, fares and stop order — this never computes them.
class SharedRoutesViewModel extends MyBaseViewModel {
  SharedRoutesViewModel(BuildContext context) {
    viewContext = context;
  }

  final SharedRideRequest _request = SharedRideRequest();

  bool routesEnabled = true;
  List<SharedRoute> routes = [];
  String? lastError;

  Future<void> initialise() async {
    await loadRoutes();
  }

  Future<void> loadRoutes() async {
    lastError = null;
    setBusy(true);
    try {
      // A single discovery call both lists routes and reveals the flag state:
      // when off, the backend returns routesEnabled:false and an empty list.
      routesEnabled = await _request.routesEnabled();
      routes = routesEnabled ? await _request.routes() : <SharedRoute>[];
    } catch (error) {
      lastError = "$error";
      setError(error);
    }
    setBusy(false);
    notifyListeners();
  }

  bool get isUnavailable => !routesEnabled;
  bool get isEmpty => routesEnabled && routes.isEmpty;

  void openRoute(SharedRoute route) {
    viewContext.push((context) => SharedRouteDetailsPage(routeId: route.id));
  }

  void retry() => loadRoutes();
}
