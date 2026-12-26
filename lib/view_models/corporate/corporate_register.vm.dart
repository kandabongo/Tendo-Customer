import 'dart:io';

import 'package:flutter/material.dart';
import 'package:fuodz/extensions/context.dart';
import 'package:fuodz/requests/corporate_admin.request.dart';
import 'package:fuodz/services/alert.service.dart';
import 'package:fuodz/utils/corporate_admin_rules.dart';
import 'package:fuodz/view_models/base.view_model.dart';
import 'package:image_picker/image_picker.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// TENDO CORPORATE — a company registers itself. It starts PENDING: nobody can book until Tendo
/// checks the details and documents and approves it.
class CorporateRegisterViewModel extends MyBaseViewModel {
  CorporateRegisterViewModel(BuildContext context) {
    viewContext = context;
  }

  final CorporateAdminRequest _request = CorporateAdminRequest();
  final ImagePicker _picker = ImagePicker();

  final nameTEC = TextEditingController();
  final registrationTEC = TextEditingController();
  final taxTEC = TextEditingController();
  final addressTEC = TextEditingController();
  final contactNameTEC = TextEditingController();
  final contactEmailTEC = TextEditingController();
  final contactPhoneTEC = TextEditingController();

  /// documentType -> file (photo of the document)
  final Map<String, File> documents = {};
  bool saving = false;

  Future<void> pickDocument(String type) async {
    final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked != null) {
      documents[type] = File(picked.path);
      notifyListeners();
    }
  }

  void removeDocument(String type) {
    documents.remove(type);
    notifyListeners();
  }

  Future<void> submit() async {
    final error = corporateRegistrationError(
      name: nameTEC.text,
      email: contactEmailTEC.text,
      phone: contactPhoneTEC.text,
      hasCertificate: documents.containsKey(kCorporateDocCertificate),
    );
    if (error != null) {
      toastError(error.tr());
      return;
    }
    saving = true;
    notifyListeners();
    try {
      final id = await _request.registerCompany({
        "name": nameTEC.text.trim(),
        "registration_no": registrationTEC.text.trim(),
        "tax_number": taxTEC.text.trim(),
        "address": addressTEC.text.trim(),
        "contact_name": contactNameTEC.text.trim(),
        "contact_email": contactEmailTEC.text.trim().isEmpty ? null : contactEmailTEC.text.trim(),
        "contact_phone": contactPhoneTEC.text.trim(),
      });
      final failed = <String>[];
      for (final e in documents.entries) {
        try {
          await _request.uploadDocument(id, e.key, e.value);
        } catch (_) {
          failed.add(corporateDocumentLabel(e.key));
        }
      }
      saving = false;
      notifyListeners();
      await AlertService.success(
        title: "Application sent".tr(),
        text: failed.isEmpty
            ? "Tendo will review your company. You can set up branches, departments, employees and budgets now; trips can be booked after approval.".tr()
            : "Your company was registered, but these documents did not upload: %s. Add them from Manage company.".tr().replaceFirst("%s", failed.join(", ")),
      );
      viewContext.pop(true);
    } catch (error) {
      saving = false;
      notifyListeners();
      toastError("$error");
    }
  }

  @override
  void dispose() {
    for (final c in [nameTEC, registrationTEC, taxTEC, addressTEC, contactNameTEC, contactEmailTEC, contactPhoneTEC]) {
      c.dispose();
    }
    super.dispose();
  }
}
