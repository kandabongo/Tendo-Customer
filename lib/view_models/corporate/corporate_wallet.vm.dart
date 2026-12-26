import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/models/corporate_admin.dart';
import 'package:fuodz/requests/corporate_admin.request.dart';
import 'package:fuodz/services/alert.service.dart';
import 'package:fuodz/utils/corporate_admin_rules.dart';
import 'package:fuodz/view_models/base.view_model.dart';
import 'package:image_picker/image_picker.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// TENDO CORPORATE — company balance, transactions, how to pay Tendo, and payment notices.
/// The company can never add money itself: a payment notice is checked by Tendo Finance against
/// the bank / mobile-money statement before the balance changes.
class CorporateWalletViewModel extends MyBaseViewModel {
  CorporateWalletViewModel(BuildContext context, this.membership) {
    viewContext = context;
  }

  final CorporateMembership membership;
  final CorporateAdminRequest _request = CorporateAdminRequest();

  CorporateWalletInfo? wallet;
  List<CorporateLedgerRow> ledger = [];
  CorporateFundingInstructions? instructions;
  List<CorporatePaymentNotice> notices = [];
  String? lastError;

  int get companyId => membership.company.id;
  bool get canNotify => membership.has("manage_finance");

  Future<void> initialise() async {
    lastError = null;
    setBusy(true);
    try {
      wallet = await _request.wallet(companyId);
      instructions = await _request.fundingInstructions(companyId);
      notices = await _request.paymentNotices(companyId);
      ledger = await _request.ledger(companyId);
    } catch (error) {
      lastError = "$error";
    }
    setBusy(false);
    notifyListeners();
  }

  /// One key per notice the user is filling in; a retry after a network error sends the same key.
  String? _noticeKey;

  String newNoticeKey() {
    _noticeKey ??= "pn-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(1 << 30)}";
    return _noticeKey!;
  }

  Future<File?> pickEvidence() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    return x == null ? null : File(x.path);
  }

  Future<bool> sendNotice({
    required String amountText,
    required String method,
    required String reference,
    String? paidOn,
    String? note,
    File? evidence,
  }) async {
    final amount = corporateAmountText(amountText);
    if (amount == null) {
      toastError("Enter the amount you paid, e.g. 5000".tr());
      return false;
    }
    if (reference.trim().length < 3) {
      toastError("Enter the reference shown on your receipt".tr());
      return false;
    }
    setBusy(true);
    try {
      await _request.sendPaymentNotice(
        companyId,
        clientKey: newNoticeKey(),
        amount: amount,
        method: method,
        payerReference: reference.trim(),
        paidOn: paidOn,
        note: note,
        evidence: evidence,
      );
      _noticeKey = null;
      await AlertService.success(
        title: "Sent to Tendo Finance".tr(),
        text: "Your balance changes only after Tendo Finance confirms the money has arrived.".tr(),
      );
      await initialise();
      return true;
    } catch (error) {
      setBusy(false);
      toastError("$error");
      return false;
    }
  }

  Future<void> withdraw(CorporatePaymentNotice n) async {
    final ok = await AlertService.showConfirm(
      title: "Withdraw payment notice".tr(),
      text: "Tendo Finance will not check this notice.".tr(),
      confirmBtnText: "Withdraw",
    );
    if (!ok) return;
    setBusy(true);
    try {
      await _request.withdrawPaymentNotice(n.id);
    } catch (error) {
      toastError("$error");
    }
    await initialise();
  }
}
