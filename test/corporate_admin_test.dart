import 'package:flutter_test/flutter_test.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/models/corporate_admin.dart';
import 'package:fuodz/utils/corporate_admin_rules.dart';

/// TENDO CORPORATE — company self-service rules and parsing (no network).
void main() {
  group('registration', () {
    test('form needs a name, a phone and the certificate', () {
      expect(corporateRegistrationError(name: "", email: "", phone: "0971234567", hasCertificate: true), contains("registered name"));
      expect(corporateRegistrationError(name: "Kafue Ltd", email: "bad", phone: "0971234567", hasCertificate: true), contains("e-mail"));
      expect(corporateRegistrationError(name: "Kafue Ltd", email: "", phone: "097", hasCertificate: true), contains("phone"));
      expect(corporateRegistrationError(name: "Kafue Ltd", email: "", phone: "0971234567", hasCertificate: false), contains("certificate"));
      expect(corporateRegistrationError(name: "Kafue Ltd", email: "hr@kafue.co.zm", phone: "+260 97 123 4567", hasCertificate: true), isNull);
    });

    test('status and document labels', () {
      expect(corporateCompanyStatusLabel("pending"), "Waiting for Tendo review");
      expect(corporateCompanyStatusLabel("active"), "Approved");
      expect(corporateDocumentLabel(kCorporateDocCertificate), "Certificate of incorporation");
      expect(kCorporateDocTypes.first, kCorporateDocCertificate);
    });
  });

  group('money and funding', () {
    test('amount text accepted only as the server expects', () {
      expect(corporateAmountText("1500"), "1500");
      expect(corporateAmountText(" 1,500.50 "), "1500.50");
      expect(corporateAmountText("0"), isNull);
      expect(corporateAmountText("-5"), isNull);
      expect(corporateAmountText("12.345"), isNull);
      expect(corporateAmountText("abc"), isNull);
    });

    test('payment notice and ledger labels never imply self-crediting', () {
      expect(corporateNoticeStatusLabel("pending"), "Waiting for Tendo Finance");
      expect(corporateNoticeStatusLabel("verified"), "Confirmed and credited");
      expect(corporateLedgerLabel("deposit"), "Payment received");
      expect(corporateLedgerLabel("capture"), "Trip paid");
      expect(kCorporatePaymentMethods, containsAll(["bank_transfer", "mobile_money"]));
    });

    test('month range for reports', () {
      expect(corporateMonthRange(DateTime(2027, 2, 14)), ["2027-02-01", "2027-02-28"]);
      expect(corporateMonthRange(DateTime(2028, 2, 3)), ["2028-02-01", "2028-02-29"]);
    });
  });

  group('permissions decide what the app shows', () {
    CorporateMembership m(String role, List<String> perms, {String status = "active"}) => CorporateMembership.fromJson({
          "member_id": 1, "company": {"id": 9, "name": "Kafue", "status": "pending"}, "role": role, "status": status, "permissions": perms,
        });

    test('owner can manage, employee cannot', () {
      expect(m("owner", ["manage_company", "manage_members", "manage_finance", "view_finance", "book_services"]).canManageAnything, isTrue);
      expect(m("employee", ["book_services"]).canManageAnything, isFalse);
      expect(m("owner", ["manage_company"], status: "suspended").canManageAnything, isFalse);
      expect(m("finance_admin", ["view_finance", "manage_finance"]).has("manage_finance"), isTrue);
      expect(m("department_manager", ["approve_bookings", "view_reports"]).has("manage_finance"), isFalse);
    });

    test('assignable roles never include owner', () {
      expect(kCorporateAssignableRoles.contains("owner"), isFalse);
      expect(kCorporateAssignableRoles.first, "employee");
    });
  });

  group('parsing', () {
    test('company details with structure and members', () {
      final c = CorporateCompanyDetails.fromJson({
        "id": 9, "name": "Kafue Logistics", "status": "pending", "payment_reference": "TCORP-000009", "documents_count": 1,
        "branches": [{"id": 1, "name": "Lusaka HQ", "manager_member_id": 4, "is_active": 1}],
        "departments": [{"id": 2, "name": "Operations", "corporate_branch_id": 1}],
        "members": [
          {"id": 4, "user_id": 77, "role": "owner", "status": "active"},
          {"id": 5, "role": "employee", "status": "invited", "invite_name": "Chanda", "invite_phone": "+260962223334"},
        ],
      });
      expect(c.isPending, isTrue);
      expect(c.paymentReference, "TCORP-000009");
      expect(c.branches.first.managerMemberId, 4);
      expect(c.departments.first.branchId, 1);
      expect(c.members[1].displayName, "Chanda");
      expect(c.members[1].isInvited, isTrue);
    });

    test('member row prefers the account name', () {
      final r = CorporateMemberRow.fromJson({"id": 3, "user_id": 8, "status": "active", "invite_name": "Old", "user_name": "Mwila Banda", "user_phone": "+26096", "service_permissions": ["transport"]});
      expect(r.displayName, "Mwila Banda");
      expect(r.phone, "+26096");
      expect(r.services, ["transport"]);
      expect(CorporateMemberRow.fromJson({"id": 4, "service_permissions": null}).services, isNull);
    });

    test('budget, policy, report, wallet, notice', () {
      final b = CorporateBudgetRow.fromJson({"id": 1, "scope_type": "member", "scope_id": 5, "service": "transport", "period": "monthly", "limit_minor": 250000, "used": "K10.00", "is_active": true});
      expect(b.limitMinor, 250000);
      final p = CorporatePolicyRow.fromJson({"max_booking_minor": 40000, "approval_threshold_minor": null, "allowed_from": "06:00:00", "allowed_days": [1, 2, 3], "require_approval_for_all": 0});
      expect(p.allowedFrom, "06:00");
      expect(p.approvalThresholdMinor, isNull);
      expect(p.requireApprovalForAll, isFalse);
      final r = CorporateReport.fromJson({
        "from": "2027-01-01", "to": "2027-01-31",
        "totals": {"trips_completed": 3, "spent_minor": 21900},
        "by_branch": [{"name": "Ndola", "trips": 2, "spent_minor": 14600}],
        "by_mode": [{"mode": "taxi", "trips": 3, "spent_minor": 21900}],
      });
      expect(r.tripsCompleted, 3);
      expect(r.byBranch.first.name, "Ndola");
      expect(r.byMode.first.name, "taxi");
      expect(CorporateWalletInfo.fromJson({"available_minor": 500000, "reserved_minor": 7340, "low_balance": false}).availableMinor, 500000);
      final n = CorporatePaymentNotice.fromJson({"id": 2, "status": "verified", "amount_minor": 150000, "credited_minor": 140000, "has_evidence": true});
      expect(n.creditedMinor, 140000);
      expect(n.isPending, isFalse);
      final i = CorporateFundingInstructions.fromJson({"reference": "TCORP-000009", "details": ["Bank: Zanaco"], "configured": true});
      expect(i.details, ["Bank: Zanaco"]);
      expect(CorporateLedgerRow.fromJson({"id": 1, "type": "deposit", "amount_minor": 100}).isCredit, isTrue);
      expect(CorporateLedgerRow.fromJson({"id": 2, "type": "capture", "amount_minor": 100}).isCredit, isFalse);
    });
  });
}
