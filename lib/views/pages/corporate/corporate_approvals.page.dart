import 'package:flutter/material.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/utils/corporate_rules.dart';
import 'package:fuodz/utils/ui_spacer.dart';
import 'package:fuodz/view_models/corporate/corporate_approvals.vm.dart';
import 'package:fuodz/views/pages/corporate/corporate_widgets.dart';
import 'package:fuodz/widgets/base.page.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:stacked/stacked.dart';
import 'package:velocity_x/velocity_x.dart';

/// TENDO CORPORATE — manager approvals: trip requests and fare changes.
class CorporateApprovalsPage extends StatelessWidget {
  const CorporateApprovalsPage({required this.membership, Key? key}) : super(key: key);

  final CorporateMembership membership;

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<CorporateApprovalsViewModel>.reactive(
      viewModelBuilder: () => CorporateApprovalsViewModel(context, membership),
      onViewModelReady: (vm) => vm.initialise(),
      builder: (context, vm, child) {
        return BasePage(
          title: "Approvals".tr(),
          showAppBar: true,
          showLeadingAction: true,
          isLoading: vm.isBusy,
          body: RefreshIndicator(onRefresh: vm.initialise, child: _body(context, vm)),
        );
      },
    );
  }

  Widget _body(BuildContext context, CorporateApprovalsViewModel vm) {
    if (vm.lastError != null && vm.isEmpty) {
      return corporateMessage(
        icon: Icons.wifi_off_rounded,
        title: "Couldn't load approvals".tr(),
        subtitle: vm.lastError,
        onRetry: vm.initialise,
      );
    }
    if (vm.isEmpty && !vm.isBusy) {
      return corporateMessage(
        icon: Icons.fact_check_rounded,
        title: "Nothing to approve".tr(),
        subtitle: "Trip requests from your team appear here.".tr(),
      );
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        if (vm.requests.isNotEmpty) "Trip requests".tr().text.semiBold.lg.make().pOnly(bottom: 8),
        ...vm.requests.map((r) => _request(context, vm, r).pOnly(bottom: 12)),
        if (vm.overruns.isNotEmpty) "Fare changes".tr().text.semiBold.lg.make().pOnly(top: 8, bottom: 8),
        ...vm.overruns.map((o) => _overrun(context, vm, o).pOnly(bottom: 12)),
      ],
    );
  }

  Widget _request(BuildContext context, CorporateApprovalsViewModel vm, CorporateApprovalRequest r) {
    final busy = vm.busy("r${r.id}");
    return CorporateCard(
      child: VStack([
        HStack([
          (r.employeeName ?? "Employee".tr()).text.semiBold.make().expand(),
          corporateMoney(r.amountMinor).text.semiBold.make(),
        ]),
        if (r.branch != null || r.department != null)
          [r.branch, r.department].whereType<String>().join(" · ").text.sm.gray600.make(),
        UiSpacer.verticalSpace(space: 6),
        ...r.reasons.map((c) => "• ${corporateApprovalReason(c).tr()}".text.sm.make()),
        UiSpacer.verticalSpace(space: 8),
        busy
            ? const LinearProgressIndicator()
            : HStack([
                TextButton(
                  onPressed: () async {
                    final reason = await askCorporateReason(context, title: "Decline trip request".tr());
                    if (reason != null) vm.reject(r, reason);
                  },
                  child: Text("Decline".tr()),
                ),
                UiSpacer.expandedSpace(),
                ElevatedButton(onPressed: () => vm.approve(r), child: Text("Approve".tr())),
              ]),
      ]),
    );
  }

  Widget _overrun(BuildContext context, CorporateApprovalsViewModel vm, CorporateFareOverrun o) {
    final busy = vm.busy("o${o.id}");
    return CorporateCard(
      color: Colors.orange.withOpacity(0.08),
      child: VStack([
        HStack([
          (o.employee ?? "Employee".tr()).text.semiBold.make().expand(),
          "+${o.amount ?? ""}".text.semiBold.make(),
        ]),
        "${"Approved fare".tr()}: ${o.authorised ?? "-"} · ${"Final fare".tr()}: ${o.finalFare ?? "-"}".text.sm.make(),
        if (o.reason != null) o.reason!.text.sm.gray600.make(),
        UiSpacer.verticalSpace(space: 6),
        "The employee is never charged. If you decline, Tendo reviews it.".tr().text.xs.gray600.make(),
        UiSpacer.verticalSpace(space: 8),
        busy
            ? const LinearProgressIndicator()
            : HStack([
                TextButton(
                  onPressed: () async {
                    final reason = await askCorporateReason(context, title: "Decline fare change".tr());
                    if (reason != null) vm.decideOverrun(o, approve: false, reason: reason);
                  },
                  child: Text("Decline".tr()),
                ),
                UiSpacer.expandedSpace(),
                ElevatedButton(onPressed: () => vm.decideOverrun(o, approve: true), child: Text("Approve".tr())),
              ]),
      ]),
    );
  }
}
