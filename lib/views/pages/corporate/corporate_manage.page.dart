import 'package:flutter/material.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/utils/corporate_admin_rules.dart';
import 'package:fuodz/utils/corporate_rules.dart';
import 'package:fuodz/utils/ui_spacer.dart';
import 'package:fuodz/view_models/corporate/corporate_manage.vm.dart';
import 'package:fuodz/views/pages/corporate/corporate_widgets.dart';
import 'package:fuodz/widgets/base.page.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:stacked/stacked.dart';
import 'package:velocity_x/velocity_x.dart';

/// TENDO CORPORATE — company owner / admin dashboard.
class CorporateManagePage extends StatelessWidget {
  const CorporateManagePage({required this.membership, Key? key}) : super(key: key);

  final CorporateMembership membership;

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<CorporateManageViewModel>.reactive(
      viewModelBuilder: () => CorporateManageViewModel(context, membership),
      onViewModelReady: (vm) => vm.initialise(),
      builder: (context, vm, child) {
        final c = vm.company;
        return BasePage(
          title: "Manage company".tr(),
          showAppBar: true,
          showLeadingAction: true,
          isLoading: vm.isBusy,
          body: RefreshIndicator(
            onRefresh: vm.initialise,
            child: c == null
                ? corporateMessage(
                    icon: Icons.business_rounded,
                    title: vm.lastError == null ? "Loading…".tr() : "Couldn't load the company".tr(),
                    subtitle: vm.lastError,
                    onRetry: vm.lastError == null ? null : vm.initialise,
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      _status(c.status, c.rejectionReason ?? c.suspensionReason),
                      UiSpacer.verticalSpace(space: 12),
                      CorporateCard(
                        child: VStack([
                          c.name.text.xl.semiBold.make(),
                          if (c.paymentReference != null)
                            "${"Payment reference".tr()}: ${c.paymentReference}".text.sm.gray600.make(),
                          UiSpacer.verticalSpace(space: 8),
                          HStack([
                            _stat("${vm.activeMembers}", "Employees".tr()),
                            _stat("${vm.invitedMembers}", "Invited".tr()),
                            _stat("${c.branches.length}", "Branches".tr()),
                            if (vm.wallet != null) _stat(corporateMoney(vm.wallet!.availableMinor), "Balance".tr()),
                          ]),
                        ]),
                      ),
                      corporateSection("Manage".tr()),
                      if (membership.has("manage_branches") || membership.has("manage_departments"))
                        _tile(Icons.account_tree_rounded, "Branches and departments".tr(), vm.openStructure),
                      if (membership.has("manage_members"))
                        _tile(Icons.groups_rounded, "Employees and roles".tr(), vm.openEmployees),
                      if (membership.has("manage_finance") || membership.has("manage_transport") || membership.has("view_finance"))
                        _tile(Icons.rule_rounded, "Budgets and travel policy".tr(), vm.openBudgets),
                      if (membership.canApprove) _tile(Icons.fact_check_rounded, "Approvals".tr(), vm.openApprovals),
                      if (membership.has("view_reports"))
                        _tile(Icons.bar_chart_rounded, "Trip and spending reports".tr(), vm.openReports),
                      if (membership.has("view_finance"))
                        _tile(Icons.account_balance_wallet_rounded, "Balance and payments".tr(), vm.openWallet),
                      if (membership.has("manage_company")) ...[
                        corporateSection("Company details".tr()),
                        _detail(vm, "name", "Company name", c.name),
                        _detail(vm, "registration_no", "Registration number", c.registrationNo),
                        _detail(vm, "tax_number", "TPIN", c.taxNumber),
                        _detail(vm, "address", "Address", c.address),
                        _detail(vm, "contact_name", "Contact person", c.contactName),
                        _detail(vm, "contact_email", "Contact e-mail", c.contactEmail),
                        _detail(vm, "contact_phone", "Contact phone", c.contactPhone),
                        corporateSection("Documents".tr()),
                        ...vm.documents.map((d) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.description_rounded),
                              title: Text(corporateDocumentLabel(d.type).tr()),
                              subtitle: Text(d.name),
                            )),
                        Wrap(
                          spacing: 8,
                          children: kCorporateDocTypes
                              .map((t) => ActionChip(
                                    avatar: const Icon(Icons.add, size: 16),
                                    label: Text(corporateDocumentLabel(t).tr()),
                                    onPressed: () => vm.addDocument(t),
                                  ))
                              .toList(),
                        ),
                      ],
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _status(String status, String? reason) {
    final color = status == "active" ? Colors.green : (status == "pending" ? Colors.orange : Colors.red);
    return CorporateCard(
      color: color.withOpacity(0.1),
      child: VStack([
        corporateCompanyStatusLabel(status).tr().text.semiBold.color(color).make(),
        if (status == "pending")
          "You can set up branches, employees, budgets and add funds now. Trips can be booked once Tendo approves."
              .tr()
              .text
              .sm
              .make(),
        if (reason != null && status != "active") reason.text.sm.make(),
      ]),
    );
  }

  Widget _stat(String value, String label) => VStack([
        value.text.semiBold.make(),
        label.text.xs.gray600.make(),
      ]).expand();

  Widget _tile(IconData icon, String title, VoidCallback onTap) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      );

  Widget _detail(CorporateManageViewModel vm, String key, String label, String? value) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label.tr()),
        subtitle: Text(value == null || value.isEmpty ? "—" : value),
        trailing: const Icon(Icons.edit_rounded, size: 18),
        onTap: () => vm.editField(key, label.tr(), value),
      );
}
