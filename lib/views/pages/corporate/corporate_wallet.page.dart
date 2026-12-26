import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/models/corporate_admin.dart';
import 'package:fuodz/utils/corporate_admin_rules.dart';
import 'package:fuodz/utils/corporate_rules.dart';
import 'package:fuodz/view_models/corporate/corporate_wallet.vm.dart';
import 'package:fuodz/views/pages/corporate/corporate_widgets.dart';
import 'package:fuodz/widgets/base.page.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:stacked/stacked.dart';
import 'package:velocity_x/velocity_x.dart';

/// TENDO CORPORATE — company balance and payments to Tendo.
class CorporateWalletPage extends StatelessWidget {
  const CorporateWalletPage({required this.membership, Key? key}) : super(key: key);

  final CorporateMembership membership;

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<CorporateWalletViewModel>.reactive(
      viewModelBuilder: () => CorporateWalletViewModel(context, membership),
      onViewModelReady: (vm) => vm.initialise(),
      builder: (context, vm, child) {
        final w = vm.wallet;
        final ins = vm.instructions;
        return BasePage(
          title: "Balance and payments".tr(),
          showAppBar: true,
          showLeadingAction: true,
          isLoading: vm.isBusy,
          body: RefreshIndicator(
            onRefresh: vm.initialise,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (vm.lastError != null) vm.lastError!.text.red600.make(),
                if (w != null)
                  CorporateCard(
                    color: Colors.green.withOpacity(0.08),
                    child: VStack([
                      "Available balance".tr().text.sm.gray600.make(),
                      corporateMoney(w.availableMinor).text.xl3.semiBold.make(),
                      "${"Held for booked trips".tr()}: ${corporateMoney(w.reservedMinor)}".text.sm.make(),
                      if (w.lowBalance) "Balance is low. Add funds to keep trips running.".tr().text.sm.orange600.make(),
                    ]),
                  ),
                corporateSection("How to pay Tendo".tr()),
                if (ins != null)
                  CorporateCard(
                    child: VStack([
                      HStack([
                        "${"Your payment reference".tr()}: ".text.sm.make(),
                        ins.reference.text.semiBold.make().expand(),
                        IconButton(
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: ins.reference));
                            vm.toastSuccessful("Copied".tr());
                          },
                        ),
                      ]),
                      if (!ins.configured) "Tendo Finance will share the account details with you.".tr().text.sm.gray600.make(),
                      ...ins.details.map((d) => d.text.sm.make()),
                      if (ins.note != null) ins.note!.tr().text.xs.gray600.make().pOnly(top: 6),
                    ]),
                  ),
                if (vm.canNotify) ...[
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () => _noticeSheet(context, vm),
                    icon: const Icon(Icons.receipt_long_rounded),
                    label: Text("I have made a payment".tr()),
                  ),
                ],
                corporateSection("Payment notices".tr()),
                if (vm.notices.isEmpty) "No payment notices yet.".tr().text.sm.gray600.make(),
                ...vm.notices.map((n) => CorporateCard(
                      child: VStack([
                        HStack([
                          corporateMoney(n.amountMinor).text.semiBold.make().expand(),
                          CorporateStatusChip(
                            status: n.status == "verified" ? "completed" : (n.isPending ? "pending_approval" : "rejected"),
                            label: corporateNoticeStatusLabel(n.status).tr(),
                          ),
                        ]),
                        "${corporatePaymentMethodLabel(n.method).tr()} · ${n.payerReference}${n.paidOn != null ? " · ${n.paidOn}" : ""}".text.sm.make(),
                        if (n.creditedMinor != null) "${"Credited".tr()}: ${corporateMoney(n.creditedMinor)}".text.sm.color(Colors.green).make(),
                        if (n.decisionReason != null && n.status != "verified") n.decisionReason!.text.sm.gray600.make(),
                        if (n.isPending && vm.canNotify)
                          Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => vm.withdraw(n), child: Text("Withdraw".tr()))),
                      ]),
                    ).pOnly(bottom: 10)),
                corporateSection("Transactions".tr()),
                if (vm.ledger.isEmpty) "No transactions yet.".tr().text.sm.gray600.make(),
                ...vm.ledger.map((t) => HStack([
                      VStack([
                        corporateLedgerLabel(t.type).tr().text.make(),
                        (t.createdAt ?? "").text.xs.gray600.make(),
                      ]).expand(),
                      "${t.isCredit ? "+" : ""}${corporateMoney(t.amountMinor)}".text.semiBold.make(),
                    ]).pOnly(bottom: 8)),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _noticeSheet(BuildContext context, CorporateWalletViewModel vm) async {
    final amountC = TextEditingController();
    final refC = TextEditingController();
    final noteC = TextEditingController();
    String method = "bank_transfer";
    DateTime paidOn = DateTime.now();
    File? evidence;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                "Tell Tendo about a payment".tr().text.semiBold.lg.make(),
                "Use your payment reference on the transfer. Nothing is added until Tendo Finance confirms it.".tr().text.xs.gray600.make(),
                TextField(controller: amountC, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: "Amount paid (K)".tr())),
                DropdownButtonFormField<String>(
                  value: method,
                  decoration: InputDecoration(labelText: "How you paid".tr()),
                  items: kCorporatePaymentMethods.map((m) => DropdownMenuItem(value: m, child: Text(corporatePaymentMethodLabel(m).tr()))).toList(),
                  onChanged: (v) => setState(() => method = v ?? "bank_transfer"),
                ),
                TextField(controller: refC, decoration: InputDecoration(labelText: "Reference on your receipt".tr())),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text("${"Paid on".tr()}: ${paidOn.year}-${paidOn.month.toString().padLeft(2, "0")}-${paidOn.day.toString().padLeft(2, "0")}"),
                  trailing: const Icon(Icons.calendar_today_rounded),
                  onTap: () async {
                    final d = await showDatePicker(context: ctx, initialDate: paidOn, firstDate: DateTime.now().subtract(const Duration(days: 90)), lastDate: DateTime.now());
                    if (d != null) setState(() => paidOn = d);
                  },
                ),
                TextField(controller: noteC, decoration: InputDecoration(labelText: "Note (optional)".tr())),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(evidence == null ? Icons.attach_file_rounded : Icons.check_circle, color: evidence == null ? null : Colors.green),
                  title: Text(evidence == null ? "Attach proof of payment (photo)".tr() : "Proof attached".tr()),
                  onTap: () async {
                    final f = await vm.pickEvidence();
                    if (f != null) setState(() => evidence = f);
                  },
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () async {
                    final d = "${paidOn.year}-${paidOn.month.toString().padLeft(2, "0")}-${paidOn.day.toString().padLeft(2, "0")}";
                    final ok = await vm.sendNotice(
                      amountText: amountC.text,
                      method: method,
                      reference: refC.text,
                      paidOn: d,
                      note: noteC.text.trim(),
                      evidence: evidence,
                    );
                    if (ok && ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: Text("Send to Tendo Finance".tr()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
