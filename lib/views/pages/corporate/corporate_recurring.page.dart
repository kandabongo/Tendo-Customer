import 'package:flutter/material.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/models/vehicle_type.dart';
import 'package:fuodz/utils/corporate_rules.dart';
import 'package:fuodz/utils/ui_spacer.dart';
import 'package:fuodz/view_models/corporate/corporate_recurring.vm.dart';
import 'package:fuodz/views/pages/corporate/corporate_widgets.dart';
import 'package:fuodz/widgets/base.page.dart';
import 'package:fuodz/widgets/buttons/custom_button.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:stacked/stacked.dart';
import 'package:velocity_x/velocity_x.dart';

/// TENDO CORPORATE — regular company-paid taxi trips (e.g. the daily commute).
class CorporateRecurringPage extends StatelessWidget {
  const CorporateRecurringPage({required this.membership, Key? key}) : super(key: key);

  final CorporateMembership membership;

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<CorporateRecurringViewModel>.reactive(
      viewModelBuilder: () => CorporateRecurringViewModel(context, membership),
      onViewModelReady: (vm) => vm.initialise(),
      builder: (context, vm, child) {
        return BasePage(
          title: "Regular trips".tr(),
          showAppBar: true,
          showLeadingAction: true,
          isLoading: vm.isBusy,
          body: RefreshIndicator(
            onRefresh: vm.initialise,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                CustomButton(
                  title: vm.showForm ? "Close".tr() : "Add a regular trip".tr(),
                  icon: vm.showForm ? Icons.close : Icons.add,
                  onPressed: vm.toggleForm,
                ).h(44),
                if (vm.showForm) _form(vm).pOnly(top: 12),
                UiSpacer.verticalSpace(space: 16),
                if (vm.lastError != null && vm.journeys.isEmpty) vm.lastError!.text.red600.make(),
                if (vm.journeys.isEmpty && vm.lastError == null && !vm.isBusy)
                  "No regular trips yet. Each one is booked ahead of time and paid by your company."
                      .tr()
                      .text
                      .gray600
                      .center
                      .make(),
                ...vm.journeys.map((j) => _journey(vm, j).pOnly(bottom: 12)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _form(CorporateRecurringViewModel vm) {
    const types = {"morning": "Morning", "evening": "Evening", "scheduled": "Other"};
    return CorporateCard(
      child: VStack([
        Wrap(
          spacing: 8,
          children: types.entries
              .map((e) => ChoiceChip(
                    label: Text(e.value.tr()),
                    selected: vm.journeyType == e.key,
                    onSelected: (_) => vm.setJourneyType(e.key),
                  ))
              .toList(),
        ),
        UiSpacer.verticalSpace(space: 10),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.trip_origin),
          title: Text(vm.pickup?.address ?? vm.pickup?.name ?? "Choose pickup".tr()),
          onTap: vm.pickPickup,
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.location_on_rounded),
          title: Text(vm.dropoff?.address ?? vm.dropoff?.name ?? "Choose drop-off".tr()),
          onTap: vm.pickDropoff,
        ),
        if (vm.vehicleTypes.isNotEmpty)
          DropdownButtonFormField<int>(
            value: vm.vehicleType?.id,
            decoration: InputDecoration(labelText: "Vehicle".tr()),
            items: vm.vehicleTypes
                .map((VehicleType v) => DropdownMenuItem<int>(value: v.id, child: Text(v.name)))
                .toList(),
            onChanged: (id) => vm.setVehicleType(vm.vehicleTypes.firstWhere((v) => v.id == id)),
          ),
        UiSpacer.verticalSpace(space: 10),
        Wrap(
          spacing: 6,
          children: List.generate(7, (i) {
            final d = i + 1;
            const names = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
            return FilterChip(
              label: Text(names[i].tr()),
              selected: vm.days.contains(d),
              onSelected: (_) => vm.toggleDay(d),
            );
          }),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.schedule_rounded),
          title: Text("${"Pickup time".tr()}: ${vm.pickupTimeString}"),
          onTap: vm.pickTime,
        ),
        CustomButton(
          title: "Save regular trip".tr(),
          loading: vm.saving,
          onPressed: vm.formComplete ? vm.save : null,
        ).h(44),
      ]),
    );
  }

  Widget _journey(CorporateRecurringViewModel vm, CorporateRecurringJourney j) {
    return CorporateCard(
      child: VStack([
        HStack([
          "${j.journeyType.tr()} · ${j.pickupTime}".text.semiBold.make().expand(),
          CorporateStatusChip(
            status: j.isActive ? "confirmed" : "cancelled",
            label: j.isActive ? "Active".tr() : "Stopped".tr(),
          ),
        ]),
        corporateDays(j.days).tr().text.sm.gray600.make(),
        if (j.pickupAddress != null) "${"From".tr()}: ${j.pickupAddress}".text.sm.make(),
        if (j.dropoffAddress != null) "${"To".tr()}: ${j.dropoffAddress}".text.sm.make(),
        if (j.isActive)
          Align(
            alignment: Alignment.centerRight,
            child: vm.busy(j.id)
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : TextButton(onPressed: () => vm.stop(j), child: Text("Stop".tr())),
          ),
      ]),
    );
  }
}
