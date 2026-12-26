import 'package:flutter/material.dart';
import 'package:fuodz/constants/app_strings.dart';
import 'package:fuodz/models/shared_route.dart';
import 'package:fuodz/utils/ui_spacer.dart';
import 'package:fuodz/view_models/shared_route_booking.vm.dart';
import 'package:fuodz/widgets/base.page.dart';
import 'package:fuodz/widgets/buttons/custom_button.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:stacked/stacked.dart';
import 'package:velocity_x/velocity_x.dart';

/// ROUTE-BASED SHARED RIDES (customer) — route details + booking in one flow:
/// view stops, operating hours and availability, pick pickup/drop-off stops and
/// seats, see the SERVER-authoritative fare (with a straight-line fallback
/// disclosure when applicable), then confirm. The backend re-validates and
/// prices everything; the app only displays and submits stop ids.
class SharedRouteDetailsPage extends StatelessWidget {
  const SharedRouteDetailsPage({
    required this.routeId,
    this.initialPickupStopId,
    this.initialDropoffStopId,
    Key? key,
  }) : super(key: key);

  final int routeId;

  /// Stops suggested for the customer's own pickup/destination (from the
  /// route search). Pre-selected so the customer can book in one step.
  final int? initialPickupStopId;
  final int? initialDropoffStopId;

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<SharedRouteBookingViewModel>.reactive(
      viewModelBuilder: () => SharedRouteBookingViewModel(
        context,
        routeId,
        initialPickupStopId: initialPickupStopId,
        initialDropoffStopId: initialDropoffStopId,
      ),
      onViewModelReady: (vm) => vm.initialise(),
      builder: (context, vm, child) {
        final route = vm.route;
        return BasePage(
          title: route?.name ?? "Route".tr(),
          showAppBar: true,
          showLeadingAction: true,
          isLoading: vm.isBusy && route == null,
          body: route == null
              ? _unavailable(vm)
              : SafeArea(
                  child: Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            _header(route),
                            UiSpacer.verticalSpace(space: 14),
                            _operatingHours(route),
                            UiSpacer.verticalSpace(space: 14),
                            _availability(route),
                            UiSpacer.verticalSpace(space: 14),
                            "Select your stops".tr().text.semiBold.make(),
                            UiSpacer.verticalSpace(space: 8),
                            _stopDropdown(
                              label: "Pickup".tr(),
                              value: vm.pickupStop,
                              items: route.pickupStops,
                              onChanged: vm.selectPickup,
                            ),
                            UiSpacer.verticalSpace(space: 10),
                            _stopDropdown(
                              label: "Drop-off".tr(),
                              value: vm.dropoffStop,
                              items: route.dropoffStops,
                              onChanged: vm.selectDropoff,
                            ),
                            if (vm.stopsChosen && !vm.localStopOrderValid) ...[
                              UiSpacer.verticalSpace(space: 8),
                              "Drop-off must come after pickup on this route."
                                  .tr()
                                  .text
                                  .red600
                                  .sm
                                  .make(),
                            ],
                            UiSpacer.verticalSpace(space: 14),
                            _seats(vm),
                            UiSpacer.verticalSpace(space: 14),
                            _paymentRow(vm),
                            UiSpacer.verticalSpace(space: 14),
                            _quoteSection(vm),
                          ],
                        ),
                      ),
                      _confirmBar(vm),
                    ],
                  ),
                ),
        );
      },
    );
  }

  // ---- header ----
  Widget _header(SharedRoute route) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.trip_origin, size: 16),
            UiSpacer.horizontalSpace(space: 6),
            Expanded(
              child: ((route.origin.label ?? route.name) +
                      "  →  " +
                      (route.destination.label ?? ""))
                  .text
                  .medium
                  .make(),
            ),
          ],
        ),
        if ((route.code ?? "").isNotEmpty) ...[
          UiSpacer.verticalSpace(space: 4),
          route.code!.text.gray600.sm.make(),
        ],
      ],
    );
  }

  // ---- operating hours (read-only; server-defined) ----
  Widget _operatingHours(SharedRoute route) {
    final oh = route.operatingHours;
    final hasHours = oh is Map && oh.isNotEmpty;
    return _section(
      icon: Icons.schedule,
      title: "Operating hours".tr(),
      child: hasHours
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: oh.entries.map<Widget>((e) {
                final windows = e.value is List
                    ? (e.value as List)
                        .map((w) => w is List && w.length >= 2
                            ? "${w[0]}–${w[1]}"
                            : "$w")
                        .join(", ")
                    : "${e.value}";
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      "${e.key}".toUpperCase().text.sm.make(),
                      windows.text.sm.gray700.make(),
                    ],
                  ),
                );
              }).toList(),
            )
          : "Open 24/7".tr().text.gray700.sm.make(),
    );
  }

  // ---- availability ----
  Widget _availability(SharedRoute route) {
    return _section(
      icon: Icons.event_seat,
      title: "Availability".tr(),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          (route.bookable
                  ? "Available now".tr()
                  : (route.isComingSoon
                      ? "Coming soon".tr()
                      : "Temporarily unavailable".tr()))
              .text
              .color(route.bookable ? Colors.green : Colors.orange)
              .make(),
          "${route.availableSeats}/${route.maxSeats} ${'seats'.tr()}"
              .text
              .gray700
              .make(),
        ],
      ),
    );
  }

  Widget _stopDropdown({
    required String label,
    required SharedRouteStop? value,
    required List<SharedRouteStop> items,
    required ValueChanged<SharedRouteStop?> onChanged,
  }) {
    // The selected value is always one of `items` (it was picked from them), but
    // guard against a stale instance so the dropdown never asserts.
    final SharedRouteStop? current = value == null
        ? null
        : (items.any((s) => s.id == value.id) ? value : null);
    return DropdownButtonFormField<SharedRouteStop>(
      value: current,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      items: items
          .map((s) => DropdownMenuItem<SharedRouteStop>(
                value: s,
                child: Text(s.name, overflow: TextOverflow.ellipsis),
              ))
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _seats(SharedRouteBookingViewModel vm) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        "Seats".tr().text.semiBold.make(),
        Row(
          children: [
            IconButton(
              onPressed: vm.seats > 1 ? () => vm.setSeats(vm.seats - 1) : null,
              icon: const Icon(Icons.remove_circle_outline),
            ),
            "${vm.seats}".text.lg.make(),
            IconButton(
              onPressed: () => vm.setSeats(vm.seats + 1),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
      ],
    );
  }

  Widget _paymentRow(SharedRouteBookingViewModel vm) {
    return InkWell(
      onTap: vm.openPaymentMethodSelection,
      child: _section(
        icon: Icons.payment,
        title: "Payment method".tr(),
        trailing: const Icon(Icons.chevron_right),
        child: (vm.paymentMethod?.name ?? "Select a payment method".tr())
            .text
            .gray700
            .make(),
      ),
    );
  }

  // ---- server-authoritative quote ----
  Widget _quoteSection(SharedRouteBookingViewModel vm) {
    if (vm.quoting) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: Center(child: CircularProgressIndicator.adaptive()),
      );
    }
    final q = vm.quote;
    if (q == null) {
      return "Select pickup and drop-off to see the fare.".tr().text.gray600.sm.make();
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              "Fare".tr().text.semiBold.make(),
              "${AppStrings.currencySymbol}${q.fare.toStringAsFixed(2)}"
                  .text
                  .xl
                  .bold
                  .make(),
            ],
          ),
          if (q.isDistanceBased && q.hasDistance) ...[
            UiSpacer.verticalSpace(space: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                "Distance".tr().text.sm.gray600.make(),
                "${q.distanceKm!.toStringAsFixed(1)} km".text.sm.gray700.make(),
              ],
            ),
          ],
          if (q.isStraightLineFallback) ...[
            UiSpacer.verticalSpace(space: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 16, color: Colors.orange),
                  UiSpacer.horizontalSpace(space: 6),
                  Expanded(
                    child:
                        "Distance is estimated (straight-line) as live road distance was unavailable."
                            .tr()
                            .text
                            .xs
                            .make(),
                  ),
                ],
              ),
            ),
          ],
          UiSpacer.verticalSpace(space: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              "Available seats".tr().text.sm.gray600.make(),
              "${q.availableSeats}".text.sm.gray700.make(),
            ],
          ),
          if (!q.bookable && (q.message ?? "").isNotEmpty) ...[
            UiSpacer.verticalSpace(space: 6),
            q.message!.text.red600.sm.make(),
          ],
        ],
      ),
    );
  }

  Widget _confirmBar(SharedRouteBookingViewModel vm) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          height: 48,
          child: CustomButton(
            title: "Confirm booking".tr(),
            loading: vm.isBusy,
            onPressed: vm.canConfirm ? vm.confirmBooking : null,
          ),
        ),
      ),
    );
  }

  Widget _unavailable(SharedRouteBookingViewModel vm) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.alt_route_rounded, size: 56, color: Colors.grey),
          UiSpacer.verticalSpace(space: 12),
          (vm.lastError ?? "This route is not available.".tr())
              .text
              .center
              .gray600
              .makeCentered()
              .px16(),
        ],
      ),
    );
  }

  Widget _section({
    required IconData icon,
    required String title,
    required Widget child,
    Widget? trailing,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16),
            UiSpacer.horizontalSpace(space: 6),
            title.text.semiBold.make(),
            if (trailing != null) ...[const Spacer(), trailing],
          ],
        ),
        UiSpacer.verticalSpace(space: 6),
        child,
      ],
    );
  }
}
