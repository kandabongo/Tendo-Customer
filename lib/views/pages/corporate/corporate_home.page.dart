import 'package:flutter/material.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/utils/corporate_rules.dart';
import 'package:fuodz/utils/ui_spacer.dart';
import 'package:fuodz/view_models/corporate/corporate_home.vm.dart';
import 'package:fuodz/views/pages/corporate/corporate_widgets.dart';
import 'package:fuodz/widgets/base.page.dart';
import 'package:fuodz/widgets/buttons/custom_button.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:stacked/stacked.dart';
import 'package:velocity_x/velocity_x.dart';

/// TENDO CORPORATE — "My company": join, allowance, and company-paid transport.
class CorporateHomePage extends StatelessWidget {
  const CorporateHomePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<CorporateHomeViewModel>.reactive(
      viewModelBuilder: () => CorporateHomeViewModel(context),
      onViewModelReady: (vm) => vm.initialise(),
      builder: (context, vm, child) {
        return BasePage(
          title: "My company".tr(),
          showAppBar: true,
          showLeadingAction: true,
          isLoading: vm.isBusy,
          body: RefreshIndicator(onRefresh: vm.initialise, child: _body(context, vm)),
        );
      },
    );
  }

  Widget _body(BuildContext context, CorporateHomeViewModel vm) {
    if (!vm.enabled) {
      return corporateMessage(
        icon: Icons.business_rounded,
        title: "Corporate accounts aren't available yet".tr(),
        subtitle: "Please check back later.".tr(),
      );
    }
    if (vm.lastError != null && vm.memberships.isEmpty && vm.invitations.isEmpty) {
      return corporateMessage(
        icon: Icons.wifi_off_rounded,
        title: "Couldn't load your company account".tr(),
        subtitle: vm.lastError,
        onRetry: vm.initialise,
      );
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        ...vm.invitations.map((inv) => _invitation(vm, inv).pOnly(bottom: 12)),
        if (vm.memberships.isEmpty && vm.invitations.isEmpty) _noCompany(vm),
        if (vm.memberships.length > 1) _companySwitcher(vm),
        if (vm.selected != null) ..._company(vm, vm.selected!),
      ],
    );
  }

  Widget _noCompany(CorporateHomeViewModel vm) {
    return VStack([
      CorporateCard(
        child: VStack([
          "No company account".tr().text.semiBold.lg.make(),
          UiSpacer.verticalSpace(space: 6),
          "When your employer adds you on Tendo, the invitation appears here. It must be sent to the phone number on this Tendo account."
              .tr()
              .text
              .gray600
              .make(),
        ]),
      ),
      UiSpacer.verticalSpace(space: 12),
      CorporateCard(
        child: VStack([
          "Run a company?".tr().text.semiBold.lg.make(),
          UiSpacer.verticalSpace(space: 6),
          "Register it for company-paid trips: add employees, set budgets and approve trips. Tendo reviews every company before trips can be booked."
              .tr()
              .text
              .gray600
              .make(),
          UiSpacer.verticalSpace(space: 10),
          CustomButton(title: "Register your company".tr(), onPressed: vm.openRegister).h(44),
        ]),
      ),
    ]);
  }

  Widget _invitation(CorporateHomeViewModel vm, CorporateInvitation inv) {
    return CorporateCard(
      color: Colors.green.withOpacity(0.08),
      child: VStack([
        "Invitation".tr().text.sm.gray600.make(),
        inv.company.name.text.semiBold.lg.make(),
        UiSpacer.verticalSpace(space: 4),
        "Role: %s".tr().replaceFirst("%s", corporateRoleLabel(inv.role).tr()).text.sm.make(),
        UiSpacer.verticalSpace(space: 10),
        CustomButton(title: "Join company".tr(), onPressed: () => vm.acceptInvitation(inv)).h(44),
      ]),
    );
  }

  Widget _companySwitcher(CorporateHomeViewModel vm) {
    return DropdownButtonFormField<int>(
      value: vm.selected?.memberId,
      decoration: InputDecoration(labelText: "Company".tr()),
      items: vm.memberships
          .map((m) => DropdownMenuItem<int>(value: m.memberId, child: Text(m.company.name)))
          .toList(),
      onChanged: (id) {
        final m = vm.memberships.firstWhere((x) => x.memberId == id);
        vm.selectCompany(m);
      },
    ).pOnly(bottom: 12);
  }

  List<Widget> _company(CorporateHomeViewModel vm, CorporateMembership m) {
    final reason = vm.cannotBookReason;
    return [
      CorporateCard(
        child: VStack([
          HStack([
            m.company.name.text.semiBold.xl.make().expand(),
            const CompanyPaidBadge(),
          ]),
          UiSpacer.verticalSpace(space: 4),
          [
            corporateRoleLabel(m.role).tr(),
            if (m.branch != null) m.branch!,
            if (m.department != null) m.department!,
          ].join(" · ").text.sm.gray600.make(),
        ]),
      ),
      UiSpacer.verticalSpace(space: 12),
      _allowance(vm),
      UiSpacer.verticalSpace(space: 12),
      if (reason != null)
        CorporateCard(
          color: Colors.orange.withOpacity(0.1),
          child: reason.text.make(),
        ).pOnly(bottom: 12),
      if (m.canManageAnything) ...[
        CustomButton(
          title: "Manage company".tr(),
          icon: Icons.admin_panel_settings_rounded,
          color: Colors.blueGrey,
          onPressed: vm.openManage,
        ).h(44),
        UiSpacer.verticalSpace(space: 10),
      ],
      CustomButton(
        title: "Book a company-paid trip".tr(),
        icon: Icons.local_taxi_rounded,
        onPressed: vm.canBook ? vm.openBooking : null,
      ).h(48),
      UiSpacer.verticalSpace(space: 10),
      _action(Icons.receipt_long_rounded, "My company trips".tr(), vm.openTrips),
      _action(Icons.repeat_rounded, "Regular trips".tr(), vm.canBook ? vm.openRecurring : null),
      if (m.canApprove)
        _action(
          Icons.fact_check_rounded,
          vm.pendingApprovals > 0
              ? "Approvals (%s)".tr().replaceFirst("%s", "${vm.pendingApprovals}")
              : "Approvals".tr(),
          vm.openApprovals,
        ),
      UiSpacer.verticalSpace(space: 16),
      kCompanyPaysNote.tr().text.sm.gray500.center.make(),
    ];
  }

  Widget _allowance(CorporateHomeViewModel vm) {
    final lines = vm.allowance?.transportLines ?? [];
    if (lines.isEmpty) {
      return CorporateCard(
        child: "No travel budget limit is set for you. Company policy still applies.".tr().text.sm.gray600.make(),
      );
    }
    return CorporateCard(
      child: VStack([
        "Your travel allowance".tr().text.semiBold.make(),
        UiSpacer.verticalSpace(space: 8),
        ...lines.map((l) {
          final ratio = l.limitMinor <= 0 ? 0.0 : (l.usedMinor / l.limitMinor).clamp(0.0, 1.0);
          return VStack([
            HStack([
              "${l.period.tr()} · ${l.scope == "member" ? "you".tr() : l.scope.tr()}".text.sm.make().expand(),
              "${corporateMoney(l.remainingMinor)} ${"left".tr()}".text.sm.semiBold.make(),
            ]),
            UiSpacer.verticalSpace(space: 4),
            LinearProgressIndicator(value: ratio.toDouble(), minHeight: 6),
            UiSpacer.verticalSpace(space: 10),
          ]);
        }),
      ]),
    );
  }

  Widget _action(IconData icon, String title, VoidCallback? onTap) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      enabled: onTap != null,
      onTap: onTap,
    );
  }
}
