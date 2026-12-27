import 'package:flutter/material.dart';
import 'package:fuodz/models/order.dart';
import 'package:fuodz/utils/shared_ride_identity.dart';
import 'package:fuodz/views/pages/taxi/shared/shared_ride_tracking.page.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// SHARED RIDES — label for a shared order in trip history and trip details:
/// "Fixed route · <name>", "Flexible shared ride", or a neutral "Shared ride"
/// when this phone has no record of the kind (never guessed as flexible).
/// Private taxi orders render nothing.
class SharedRideLabel extends StatefulWidget {
  const SharedRideLabel(this.order, {this.showTrackButton = false, Key? key})
      : super(key: key);

  final Order order;

  /// Trip details: offer to reopen the live shared-ride screen while ongoing.
  final bool showTrackButton;

  @override
  State<SharedRideLabel> createState() => _SharedRideLabelState();
}

class _SharedRideLabelState extends State<SharedRideLabel> {
  SharedRideIdentity? _identity;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant SharedRideLabel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.sharedTripId != widget.order.sharedTripId) _load();
  }

  Future<void> _load() async {
    final id = await SharedRideIdentityStore.load(widget.order.sharedTripId);
    if (mounted) setState(() => _identity = id);
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    if (!order.isSharedRide) return const SizedBox.shrink();
    final kind = sharedRideKindFor(_identity);
    final color = _identity == null
        ? const Color(0xFF455A64)
        : kind.isFixedRoute
            ? const Color(0xFF0D47A1)
            : const Color(0xFF1B5E20);
    final canTrack = widget.showTrackButton &&
        order.sharedTripId != null &&
        order.isOngoing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(children: [
          Icon(
              kind.isFixedRoute
                  ? Icons.alt_route_rounded
                  : Icons.people_alt_rounded,
              color: color,
              size: 18),
          const SizedBox(width: 6),
          Expanded(
            child: Text(kind.title.tr(),
                style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          ),
        ]),
        if (kind.subtitle != null)
          Padding(
            padding: const EdgeInsets.only(left: 24, top: 2),
            child: Text(kind.subtitle!.tr(),
                style: TextStyle(color: color, fontSize: 12)),
          ),
        if (canTrack)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: OutlinedButton.icon(
              icon: const Icon(Icons.my_location_rounded, size: 18),
              label: Text("Track shared ride".tr()),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => SharedRideTrackingPage(
                  tripId: order.sharedTripId!,
                  identity: _identity,
                ),
              )),
            ),
          ),
      ],
    );
  }
}
