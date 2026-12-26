import 'package:flutter/material.dart';
import 'package:fuodz/utils/corporate_admin_rules.dart';
import 'package:fuodz/utils/ui_spacer.dart';
import 'package:fuodz/view_models/corporate/corporate_register.vm.dart';
import 'package:fuodz/views/pages/corporate/corporate_widgets.dart';
import 'package:fuodz/widgets/base.page.dart';
import 'package:fuodz/widgets/buttons/custom_button.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:stacked/stacked.dart';
import 'package:velocity_x/velocity_x.dart';

/// TENDO CORPORATE — register a company for company-paid transport.
class CorporateRegisterPage extends StatelessWidget {
  const CorporateRegisterPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<CorporateRegisterViewModel>.reactive(
      viewModelBuilder: () => CorporateRegisterViewModel(context),
      builder: (context, vm, child) {
        Widget field(TextEditingController c, String label, {TextInputType? type}) => TextField(
              controller: c,
              keyboardType: type,
              decoration: InputDecoration(labelText: label.tr()),
            ).pOnly(bottom: 10);
        return BasePage(
          title: "Register your company".tr(),
          showAppBar: true,
          showLeadingAction: true,
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              CorporateCard(
                child: "You become the company owner. Tendo checks your details and documents before anyone can book company-paid trips."
                    .tr()
                    .text
                    .sm
                    .make(),
              ),
              corporateSection("Company".tr()),
              field(vm.nameTEC, "Registered company name"),
              field(vm.registrationTEC, "Registration number (PACRA)"),
              field(vm.taxTEC, "TPIN"),
              field(vm.addressTEC, "Physical address"),
              corporateSection("Contact".tr()),
              field(vm.contactNameTEC, "Contact person"),
              field(vm.contactEmailTEC, "Contact e-mail", type: TextInputType.emailAddress),
              field(vm.contactPhoneTEC, "Contact phone", type: TextInputType.phone),
              corporateSection("Documents".tr()),
              ...kCorporateDocTypes.map((t) {
                final f = vm.documents[t];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(f == null ? Icons.upload_file_rounded : Icons.check_circle, color: f == null ? null : Colors.green),
                  title: Text(corporateDocumentLabel(t).tr()),
                  subtitle: Text(t == kCorporateDocCertificate ? "Required".tr() : "Optional".tr()),
                  trailing: f == null
                      ? TextButton(onPressed: () => vm.pickDocument(t), child: Text("Add photo".tr()))
                      : IconButton(icon: const Icon(Icons.close), onPressed: () => vm.removeDocument(t)),
                );
              }),
              UiSpacer.verticalSpace(space: 16),
              CustomButton(title: "Send application".tr(), loading: vm.saving, onPressed: vm.submit).h(48),
            ],
          ),
        );
      },
    );
  }
}
