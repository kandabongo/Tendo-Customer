import 'package:flutter/material.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/models/corporate_admin.dart';
import 'package:fuodz/utils/corporate_rules.dart';
import 'package:fuodz/view_models/corporate/corporate_reports.vm.dart';
import 'package:fuodz/views/pages/corporate/corporate_widgets.dart';
import 'package:fuodz/widgets/base.page.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:stacked/stacked.dart';
import 'package:velocity_x/velocity_x.dart';

/// TENDO CORPORATE — company trips and spending.
class CorporateReportsPage extends StatelessWidget {
  const CorporateReportsPage({required this.membership, Key? key}) : super(key: key);

  final CorporateMembership membership;

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<CorporateReportsViewModel>.reactive(
      viewModelBuilder: () => CorporateReportsViewModel(context, membership),
      onViewModelReady: (vm) => vm.initialise(),
      builder: (context, vm, child) {
        final r = vm.report;
        return BasePage(
          title: "Trips and spending".tr(),
          showAppBar: true,
          showLeadingAction: true,
          isLoading: vm.isBusy,
          body: RefreshIndicator(
            onRefresh: vm.initialise,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                CorporateCard(
                  onTap: vm.pickRange,
                  child: HStack([
                    const Icon(Icons.date_range_rounded),
                    const SizedBox(width: 10),
                    "${vm.from} → ${vm.to}".text.make().expand(),
                    "Change".tr().text.color(Colors.green).make(),
                  ]),
                ),
                if (vm.lastError != null) vm.lastError!.text.red600.make().pOnly(top: 10),
                if (r != null) ...[
                  const SizedBox(height: 12),
                  CorporateCard(
                    color: Colors.green.withOpacity(0.08),
                    child: VStack([
                      "Company paid".tr().text.sm.gray600.make(),
                      corporateMoney(r.spentMinor).text.xl2.semiBold.make(),
                      "${r.tripsCompleted} ${"completed".tr()} · ${r.tripsCancelled} ${"cancelled".tr()} · ${r.tripsRejected} ${"not approved".tr()} · ${r.pendingApproval} ${"awaiting approval".tr()}"
                          .text
                          .sm
                          .make(),
                    ]),
                  ),
                  _table("By employee".tr(), r.byEmployee),
                  _table("By branch".tr(), r.byBranch),
                  _table("By department".tr(), r.byDepartment),
                  _table("By trip type".tr(), r.byMode.map((m) => CorporateReportLine(name: _mode(m.name), trips: m.trips, spentMinor: m.spentMinor)).toList()),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  String _mode(String m) {
    switch (m) {
      case kCorporateModeSharedFlexible:
        return "Shared ride".tr();
      case kCorporateModeSharedRoute:
        return "Shared route".tr();
      default:
        return "Taxi".tr();
    }
  }

  Widget _table(String title, List<CorporateReportLine> lines) {
    if (lines.isEmpty) return const SizedBox.shrink();
    return VStack([
      corporateSection(title),
      ...lines.map((l) => HStack([
            (l.name == "—" ? "Not assigned".tr() : l.name).text.make().expand(),
            "${l.trips}".text.gray600.make().pOnly(right: 16),
            corporateMoney(l.spentMinor).text.semiBold.make(),
          ]).pOnly(bottom: 6)),
    ]);
  }
}
