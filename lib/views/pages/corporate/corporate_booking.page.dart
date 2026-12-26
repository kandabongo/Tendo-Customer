import 'package:flutter/material.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/models/shared_route.dart';
import 'package:fuodz/models/vehicle_type.dart';
import 'package:fuodz/utils/corporate_rules.dart';
import 'package:fuodz/utils/ui_spacer.dart';
import 'package:fuodz/view_models/corporate/corporate_booking.vm.dart';
import 'package:fuodz/views/pages/corporate/corporate_widgets.dart';
import 'package:fuodz/widgets/base.page.dart';
import 'package:fuodz/widgets/buttons/custom_button.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:stacked/stacked.dart';
import 'package:velocity_x/velocity_x.dart';

/// TENDO CORPORATE — book a company-paid taxi, flexible shared ride or route shared ride.
class CorporateBookingPage extends StatelessWidget {
  const CorporateBookingPage({required this.membership, Key? key}) : super(key: key);

  final CorporateMembership membership;

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<CorporateBookingViewModel>.reactive(
      viewModelBuilder: () => CorporateBookingViewModel(context, membership),
      onViewModelReady: (vm) => vm.initialise(),
      builder: (context, vm, child) {
        return BasePage(
          title: "Company-paid trip".tr(),
          showAppBar: true,
          showLeadingAction: true,
          isLoading: vm.isBusy,
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              HStack([
                membership.company.name.text.semiBold.lg.make().expand(),
                const CompanyPaidBadge(),
              ]),
              UiSpacer.verticalSpace(space: 14),
              _modes(vm),
              UiSpacer.verticalSpace(space: 14),
              if (vm.mode == kCorporateModeSharedRoute) ..._routeFields(vm) else ..._pointFields(vm),
              UiSpacer.verticalSpace(space: 14),
              _fare(vm),
              if (vm.message != null)
                CorporateCard(color: Colors.red.withOpacity(0.08), child: vm.message!.text.make())
                    .pOnly(top: 10),
              UiSpacer.verticalSpace(space: 16),
              CustomButton(
                title: vm.scheduled ? "Schedule trip".tr() : "Book trip".tr(),
                loading: vm.booking,
                onPressed: vm.canConfirm ? vm.confirm : null,
              ).h(48),
              UiSpacer.verticalSpace(space: 10),
              kCompanyPaysNote.tr().text.sm.gray500.center.make(),
            ],
          ),
        );
      },
    );
  }

  Widget _modes(CorporateBookingViewModel vm) {
    final options = <String, String>{
      kCorporateModeTaxi: "Taxi",
      kCorporateModeSharedFlexible: "Shared ride",
      if (vm.routesEnabled && vm.routes.isNotEmpty) kCorporateModeSharedRoute: "Shared route",
    };
    return Wrap(
      spacing: 8,
      children: options.entries
          .map((e) => ChoiceChip(
                label: Text(e.value.tr()),
                selected: vm.mode == e.key,
                onSelected: (_) => vm.setMode(e.key),
              ))
          .toList(),
    );
  }

  List<Widget> _pointFields(CorporateBookingViewModel vm) {
    return [
      _place(
        icon: Icons.trip_origin,
        label: "Pickup".tr(),
        value: vm.pickup?.address ?? vm.pickup?.name,
        onTap: vm.pickPickup,
      ),
      UiSpacer.verticalSpace(space: 8),
      _place(
        icon: Icons.location_on_rounded,
        label: "Drop-off".tr(),
        value: vm.dropoff?.address ?? vm.dropoff?.name,
        onTap: vm.pickDropoff,
      ),
      UiSpacer.verticalSpace(space: 12),
      if (vm.vehicleTypes.isNotEmpty)
        DropdownButtonFormField<int>(
          value: vm.vehicleType?.id,
          decoration: InputDecoration(labelText: "Vehicle".tr()),
          items: vm.vehicleTypes
              .map((VehicleType v) => DropdownMenuItem<int>(value: v.id, child: Text(v.name)))
              .toList(),
          onChanged: (id) => vm.setVehicleType(vm.vehicleTypes.firstWhere((v) => v.id == id)),
        ),
      if (vm.mode == kCorporateModeTaxi) ...[
        UiSpacer.verticalSpace(space: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text("Schedule for later".tr()),
          subtitle: vm.scheduledAt == null
              ? null
              : Text(corporateScheduleString(vm.scheduledAt!)),
          value: vm.scheduled,
          onChanged: vm.toggleSchedule,
        ),
        if (vm.scheduled)
          TextButton.icon(
            onPressed: vm.pickScheduleTime,
            icon: const Icon(Icons.schedule_rounded),
            label: Text("Change pickup time".tr()),
          ),
      ] else
        "Shared rides can only be booked for now.".tr().text.sm.gray600.make().pOnly(top: 8),
    ];
  }

  List<Widget> _routeFields(CorporateBookingViewModel vm) {
    final route = vm.route;
    return [
      DropdownButtonFormField<int>(
        value: route?.id,
        decoration: InputDecoration(labelText: "Route".tr()),
        items: vm.routes
            .map((SharedRoute r) => DropdownMenuItem<int>(value: r.id, child: Text(r.name)))
            .toList(),
        onChanged: (id) => vm.setRoute(vm.routes.firstWhere((r) => r.id == id)),
      ),
      if (route != null) ...[
        UiSpacer.verticalSpace(space: 8),
        DropdownButtonFormField<int>(
          value: vm.pickupStop?.id,
          decoration: InputDecoration(labelText: "Pickup stop".tr()),
          items: route.pickupStops
              .map((SharedRouteStop s) => DropdownMenuItem<int>(value: s.id, child: Text(s.name)))
              .toList(),
          onChanged: (id) => vm.setPickupStop(route.pickupStops.firstWhere((s) => s.id == id)),
        ),
        UiSpacer.verticalSpace(space: 8),
        DropdownButtonFormField<int>(
          value: vm.dropoffStop?.id,
          decoration: InputDecoration(labelText: "Drop-off stop".tr()),
          items: route.dropoffStops
              .where((s) => vm.pickupStop == null || s.sequence > vm.pickupStop!.sequence)
              .map((SharedRouteStop s) => DropdownMenuItem<int>(value: s.id, child: Text(s.name)))
              .toList(),
          onChanged: (id) => vm.setDropoffStop(route.dropoffStops.firstWhere((s) => s.id == id)),
        ),
      ],
    ];
  }

  Widget _place({required IconData icon, required String label, String? value, required VoidCallback onTap}) {
    return CorporateCard(
      onTap: onTap,
      child: HStack([
        Icon(icon, size: 18),
        UiSpacer.horizontalSpace(space: 10),
        VStack([
          label.text.sm.gray600.make(),
          (value ?? "Choose location".tr()).text.make(),
        ]).expand(),
        const Icon(Icons.chevron_right),
      ]),
    );
  }

  Widget _fare(CorporateBookingViewModel vm) {
    if (vm.quoting) {
      return CorporateCard(child: "Getting the company fare…".tr().text.gray600.make());
    }
    final q = vm.quote;
    if (q == null) {
      return CorporateCard(
        child: "Choose your trip to see what your company will pay.".tr().text.gray600.make(),
      );
    }
    return CorporateCard(
      color: Colors.green.withOpacity(0.08),
      child: VStack([
        "Company pays".tr().text.sm.gray600.make(),
        corporateMoney(q.fareMinor).text.xl2.semiBold.make(),
        if (vm.mode == kCorporateModeTaxi) "Fixed fare. It will not change at the end of the trip.".tr().text.sm.make(),
        "Company policy may send this trip to your manager for approval.".tr().text.xs.gray600.make().pOnly(top: 4),
        if (!q.eligible)
          "Company-paid transport isn't available for you right now.".tr().text.sm.orange600.make().pOnly(top: 6),
      ]),
    );
  }
}
