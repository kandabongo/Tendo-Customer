/// TENDO CORPORATE — pure helpers for the company self-service screens (testable, no network).

const String kCorporateDocCertificate = "certificate_of_incorporation";
const String kCorporateDocTax = "tax_registration";
const String kCorporateDocAuthorisation = "authorisation_letter";
const List<String> kCorporateDocTypes = [kCorporateDocCertificate, kCorporateDocTax, kCorporateDocAuthorisation];

String corporateDocumentLabel(String type) {
  switch (type) {
    case kCorporateDocCertificate:
      return "Certificate of incorporation";
    case kCorporateDocTax:
      return "Tax registration (TPIN)";
    case kCorporateDocAuthorisation:
      return "Letter authorising you to act for the company";
    default:
      return type.replaceAll("_", " ");
  }
}

/// Returns a message when the registration form is not ready, otherwise null.
String? corporateRegistrationError({
  required String name,
  required String email,
  required String phone,
  required bool hasCertificate,
}) {
  if (name.trim().length < 2) return "Enter the company's registered name.";
  final e = email.trim();
  if (e.isNotEmpty && !RegExp(r"^[^@\s]+@[^@\s]+\.[^@\s]+$").hasMatch(e)) return "Enter a valid contact e-mail.";
  if (phone.replaceAll(RegExp(r"\D"), "").length < 9) return "Enter a contact phone number.";
  if (!hasCertificate) return "Add a photo of the certificate of incorporation.";
  return null;
}

/// Company status in plain words for the owner.
String corporateCompanyStatusLabel(String status) {
  switch (status) {
    case "pending":
      return "Waiting for Tendo review";
    case "active":
      return "Approved";
    case "suspended":
      return "Suspended by Tendo";
    case "rejected":
      return "Not approved";
    default:
      return status;
  }
}

/// Roles the app can assign. Only people with "assign roles" may give anything but employee.
const List<String> kCorporateAssignableRoles = [
  "employee",
  "department_manager",
  "branch_manager",
  "transport_admin",
  "finance_admin",
];

/// Kwacha text as the server expects ("1500" or "1500.50"), or null when invalid.
String? corporateAmountText(String input) {
  final t = input.trim().replaceAll(",", "");
  if (!RegExp(r"^\d{1,10}(\.\d{1,2})?$").hasMatch(t)) return null;
  if (double.parse(t) <= 0) return null;
  return t;
}

const List<String> kCorporatePaymentMethods = ["bank_transfer", "mobile_money", "cheque", "other"];

String corporatePaymentMethodLabel(String m) {
  switch (m) {
    case "bank_transfer":
      return "Bank transfer";
    case "mobile_money":
      return "Mobile money";
    case "cheque":
      return "Cheque";
    default:
      return "Other";
  }
}

String corporateNoticeStatusLabel(String s) {
  switch (s) {
    case "pending":
      return "Waiting for Tendo Finance";
    case "verified":
      return "Confirmed and credited";
    case "rejected":
      return "Not confirmed";
    case "cancelled":
      return "Withdrawn";
    default:
      return s;
  }
}

String corporateLedgerLabel(String type) {
  switch (type) {
    case "deposit":
      return "Payment received";
    case "reservation":
      return "Held for a trip";
    case "reservation_release":
      return "Hold released";
    case "capture":
      return "Trip paid";
    case "refund":
      return "Refund";
    case "adjustment_credit":
      return "Correction (credit)";
    case "adjustment_debit":
      return "Correction (debit)";
    default:
      return type.replaceAll("_", " ");
  }
}

/// First and last day of the current month as Y-m-d (report default).
List<String> corporateMonthRange(DateTime now) {
  String d(DateTime x) => "${x.year}-${x.month.toString().padLeft(2, "0")}-${x.day.toString().padLeft(2, "0")}";
  final first = DateTime(now.year, now.month, 1);
  final last = DateTime(now.year, now.month + 1, 0);
  return [d(first), d(last)];
}
