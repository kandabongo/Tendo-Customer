import 'package:flutter/material.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/utils/corporate_rules.dart';
import 'package:fuodz/utils/ui_spacer.dart';
import 'package:fuodz/view_models/corporate/corporate_trips.vm.dart';
import 'package:fuodz/views/pages/corporate/corporate_widgets.dart';
import 'package:fuodz/widgets/base.page.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:stacked/stacked.dart';
import 'package:velocity_x/velocity_x.dart';

/// TENDO CORPORATE — the employee's company-paid trips.
class CorporateTripsPage extends StatelessWidget {
  const CorporateTripsPage({required this.membership, Key? key}) : super(key: key);

  final CorporateMembership membership;

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<CorporateTripsViewModel>.reactive(
      viewModelBuilder: () => CorporateTripsViewModel(context, membership),
      onViewModelReady: (vm) => vm.initialise(),
      builder: (context, vm, child) {
        return BasePage(
          title: "My company trips".tr(),
          showAppBar: true,
          showLeadingAction: true,
          isLoading: vm.isBusy,
          body: RefreshIndicator(onRefresh: vm.initialise, child: _body(vm)),
        );
      },
    );
  }

  Widget _body(CorporateTripsViewModel vm) {
    if (vm.lastError != null && vm.trips.isEmpty) {
      return corporateMessage(
        icon: Icons.wifi_off_rounded,
        title: "Couldn't load your trips".tr(),
        subtitle: vm.lastError,
        onRetry: vm.initialise,
      );
    }
    if (vm.trips.isEmpty && !vm.isBusy) {
      return corporateMessage(
        icon: Icons.receipt_long_rounded,
        title: "No company trips yet".tr(),
        subtitle: "Trips your company pays for appear here.".tr(),
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: vm.trips.length,
      separatorBuilder: (_, __) => UiSpacer.verticalSpace(space: 12),
      itemBuilder: (context, i) => _trip(vm, vm.trips[i]),
    );
  }

  String _modeLabel(String mode) {
    switch (mode) {
      case kCorporateModeSharedFlexible:
        return "Shared ride".tr();
      case kCorporateModeSharedRoute:
        return "Shared route".tr();
      default:
        return "Taxi".tr();
    }
  }

  Widget _trip(CorporateTripsViewModel vm, CorporateBooking b) {
    final paid = b.chargedMinor > 0 ? b.chargedMinor : b.fareMinor;
    final opening = vm.busy("open-${b.id}");
    return CorporateCard(
      onTap: (b.orderId != null && !opening) ? () => vm.open(b) : null,
      child: VStack([
        HStack([
          "${_modeLabel(b.mode)}${b.orderCode != null ? " · #${b.orderCode}" : ""}".text.semiBold.make().expand(),
          CorporateStatusChip(status: b.status, label: corporateStatusLabel(b.status).tr()),
        ]),
        UiSpacer.verticalSpace(space: 6),
        if (b.pickupAddress != null) "${"From".tr()}: ${b.pickupAddress}".text.sm.gray700.make(),
        if (b.dropoffAddress != null) "${"To".tr()}: ${b.dropoffAddress}".text.sm.gray700.make(),
        if (b.scheduledFor != null) "${"Pickup".tr()}: ${b.scheduledFor}".text.sm.gray700.make(),
        UiSpacer.verticalSpace(space: 6),
        HStack([
          "${b.status == "completed" ? "Company paid".tr() : "Company pays".tr()} ${corporateMoney(paid)}"
              .text
              .sm
              .semiBold
              .make()
              .expand(),
          if (b.canCancel || corporateCanCancel(b.status))
            vm.busy(b.id)
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : TextButton(onPressed: () => vm.cancel(b), child: Text("Cancel".tr())),
        ]),
        if (b.failureReason != null && corporateIsFinal(b.status) && b.status != "completed")
          b.failureReason!.text.xs.gray600.make(),
      ]),
    );
  }
}
