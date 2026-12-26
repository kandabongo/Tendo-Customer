/// TENDO CORPORATE — company self-service models (owner / admins / managers). Tolerant parsing.

int _int(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse("${v ?? ""}") ?? 0;
}

int? _intOrNull(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse("$v");
}

String? _str(dynamic v) => v == null ? null : "$v";

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<dynamic> _list(dynamic v) => v is List ? v : const [];

class CorporateUnit {
  final int id;
  final String name;
  final int? branchId;
  final int? managerMemberId;
  final bool isActive;

  CorporateUnit({required this.id, this.name = "", this.branchId, this.managerMemberId, this.isActive = true});

  factory CorporateUnit.fromJson(dynamic json) {
    final j = _map(json);
    return CorporateUnit(
      id: _int(j["id"]),
      name: _str(j["name"]) ?? "",
      branchId: _intOrNull(j["corporate_branch_id"]),
      managerMemberId: _intOrNull(j["manager_member_id"]),
      isActive: j["is_active"] == null || j["is_active"] == true || j["is_active"] == 1,
    );
  }
}

class CorporateMemberRow {
  final int id;
  final int? userId;
  final String role;
  final String status;
  final String? inviteName;
  final String? invitePhone;
  final int? branchId;
  final int? departmentId;
  final List<String>? services;
  final String? inviteToken;
  final String? userName;
  final String? userPhone;

  CorporateMemberRow({
    required this.id,
    this.userId,
    this.role = "employee",
    this.status = "invited",
    this.inviteName,
    this.invitePhone,
    this.branchId,
    this.departmentId,
    this.services,
    this.inviteToken,
    this.userName,
    this.userPhone,
  });

  bool get isInvited => status == "invited";
  bool get isActive => status == "active";
  bool get isSuspended => status == "suspended";

  String get displayName => userName ?? inviteName ?? invitePhone ?? "#$id";
  String? get phone => userPhone ?? invitePhone;

  factory CorporateMemberRow.fromJson(dynamic json) {
    final j = _map(json);
    final s = j["service_permissions"];
    return CorporateMemberRow(
      id: _int(j["id"]),
      userId: _intOrNull(j["user_id"]),
      role: _str(j["role"]) ?? "employee",
      status: _str(j["status"]) ?? "invited",
      inviteName: _str(j["invite_name"]),
      invitePhone: _str(j["invite_phone"]),
      branchId: _intOrNull(j["corporate_branch_id"]),
      departmentId: _intOrNull(j["corporate_department_id"]),
      services: s is List ? s.map((e) => "$e").toList() : null,
      inviteToken: _str(j["invite_token"]),
      userName: _str(j["user_name"]),
      userPhone: _str(j["user_phone"]),
    );
  }
}

class CorporateCompanyDetails {
  final int id;
  final String name;
  final String status;
  final String? registrationNo;
  final String? taxNumber;
  final String? address;
  final String? contactName;
  final String? contactEmail;
  final String? contactPhone;
  final String? rejectionReason;
  final String? suspensionReason;
  final String? paymentReference;
  final int documentsCount;
  final List<CorporateUnit> branches;
  final List<CorporateUnit> departments;
  final List<CorporateMemberRow> members;

  CorporateCompanyDetails({
    required this.id,
    this.name = "",
    this.status = "pending",
    this.registrationNo,
    this.taxNumber,
    this.address,
    this.contactName,
    this.contactEmail,
    this.contactPhone,
    this.rejectionReason,
    this.suspensionReason,
    this.paymentReference,
    this.documentsCount = 0,
    this.branches = const [],
    this.departments = const [],
    this.members = const [],
  });

  bool get isPending => status == "pending";
  bool get isActive => status == "active";
  bool get isRejected => status == "rejected";
  bool get isSuspended => status == "suspended";

  factory CorporateCompanyDetails.fromJson(dynamic json) {
    final j = _map(json);
    return CorporateCompanyDetails(
      id: _int(j["id"]),
      name: _str(j["name"]) ?? "",
      status: _str(j["status"]) ?? "pending",
      registrationNo: _str(j["registration_no"]),
      taxNumber: _str(j["tax_number"]),
      address: _str(j["address"]),
      contactName: _str(j["contact_name"]),
      contactEmail: _str(j["contact_email"]),
      contactPhone: _str(j["contact_phone"]),
      rejectionReason: _str(j["rejection_reason"]),
      suspensionReason: _str(j["suspension_reason"]),
      paymentReference: _str(j["payment_reference"]),
      documentsCount: _int(j["documents_count"]),
      branches: _list(j["branches"]).map((e) => CorporateUnit.fromJson(e)).toList(),
      departments: _list(j["departments"]).map((e) => CorporateUnit.fromJson(e)).toList(),
      members: _list(j["members"]).map((e) => CorporateMemberRow.fromJson(e)).toList(),
    );
  }
}

class CorporateDocument {
  final int id;
  final String type;
  final String name;
  final String? createdAt;

  CorporateDocument({required this.id, this.type = "", this.name = "", this.createdAt});

  factory CorporateDocument.fromJson(dynamic json) {
    final j = _map(json);
    return CorporateDocument(
      id: _int(j["id"]),
      type: _str(j["type"]) ?? "",
      name: _str(j["original_name"]) ?? "",
      createdAt: _str(j["created_at"]),
    );
  }
}

class CorporateBudgetRow {
  final int id;
  final String scopeType;
  final int? scopeId;
  final String service;
  final String period;
  final int limitMinor;
  final String? used;
  final bool isActive;

  CorporateBudgetRow({
    required this.id,
    this.scopeType = "company",
    this.scopeId,
    this.service = "all",
    this.period = "monthly",
    this.limitMinor = 0,
    this.used,
    this.isActive = true,
  });

  factory CorporateBudgetRow.fromJson(dynamic json) {
    final j = _map(json);
    return CorporateBudgetRow(
      id: _int(j["id"]),
      scopeType: _str(j["scope_type"]) ?? "company",
      scopeId: _intOrNull(j["scope_id"]),
      service: _str(j["service"]) ?? "all",
      period: _str(j["period"]) ?? "monthly",
      limitMinor: _int(j["limit_minor"]),
      used: _str(j["used"]),
      isActive: j["is_active"] == null || j["is_active"] == true || j["is_active"] == 1,
    );
  }
}

class CorporatePolicyRow {
  final int? maxBookingMinor;
  final String overMaxAction;
  final int? approvalThresholdMinor;
  final bool requireApprovalForAll;
  final String overBudgetAction;
  final int? maxBookingsPerDay;
  final String? allowedFrom;
  final String? allowedUntil;
  final List<int> allowedDays;
  final bool isActive;

  CorporatePolicyRow({
    this.maxBookingMinor,
    this.overMaxAction = "approval",
    this.approvalThresholdMinor,
    this.requireApprovalForAll = false,
    this.overBudgetAction = "approval",
    this.maxBookingsPerDay,
    this.allowedFrom,
    this.allowedUntil,
    this.allowedDays = const [],
    this.isActive = true,
  });

  factory CorporatePolicyRow.fromJson(dynamic json) {
    final j = _map(json);
    String? hhmm(dynamic v) {
      final s = _str(v);
      if (s == null || s.isEmpty) return null;
      return s.length >= 5 ? s.substring(0, 5) : s;
    }

    return CorporatePolicyRow(
      maxBookingMinor: _intOrNull(j["max_booking_minor"]),
      overMaxAction: _str(j["over_max_action"]) ?? "approval",
      approvalThresholdMinor: _intOrNull(j["approval_threshold_minor"]),
      requireApprovalForAll: j["require_approval_for_all"] == true || j["require_approval_for_all"] == 1,
      overBudgetAction: _str(j["over_budget_action"]) ?? "approval",
      maxBookingsPerDay: _intOrNull(j["max_bookings_per_day"]),
      allowedFrom: hhmm(j["allowed_from"]),
      allowedUntil: hhmm(j["allowed_until"]),
      allowedDays: _list(j["allowed_days"]).map((e) => _int(e)).toList(),
      isActive: j["is_active"] == null || j["is_active"] == true || j["is_active"] == 1,
    );
  }
}

class CorporateReportLine {
  final String name;
  final int trips;
  final int spentMinor;

  CorporateReportLine({this.name = "", this.trips = 0, this.spentMinor = 0});

  factory CorporateReportLine.fromJson(dynamic json) {
    final j = _map(json);
    return CorporateReportLine(
      name: _str(j["name"]) ?? _str(j["mode"]) ?? "",
      trips: _int(j["trips"]),
      spentMinor: _int(j["spent_minor"]),
    );
  }
}

class CorporateReport {
  final String from;
  final String to;
  final int tripsCompleted;
  final int tripsCancelled;
  final int tripsRejected;
  final int pendingApproval;
  final int spentMinor;
  final List<CorporateReportLine> byBranch;
  final List<CorporateReportLine> byDepartment;
  final List<CorporateReportLine> byEmployee;
  final List<CorporateReportLine> byMode;

  CorporateReport({
    this.from = "",
    this.to = "",
    this.tripsCompleted = 0,
    this.tripsCancelled = 0,
    this.tripsRejected = 0,
    this.pendingApproval = 0,
    this.spentMinor = 0,
    this.byBranch = const [],
    this.byDepartment = const [],
    this.byEmployee = const [],
    this.byMode = const [],
  });

  factory CorporateReport.fromJson(dynamic json) {
    final j = _map(json);
    final t = _map(j["totals"]);
    List<CorporateReportLine> lines(dynamic v) => _list(v).map((e) => CorporateReportLine.fromJson(e)).toList();
    return CorporateReport(
      from: _str(j["from"]) ?? "",
      to: _str(j["to"]) ?? "",
      tripsCompleted: _int(t["trips_completed"]),
      tripsCancelled: _int(t["trips_cancelled"]),
      tripsRejected: _int(t["trips_rejected"]),
      pendingApproval: _int(t["pending_approval"]),
      spentMinor: _int(t["spent_minor"]),
      byBranch: lines(j["by_branch"]),
      byDepartment: lines(j["by_department"]),
      byEmployee: lines(j["by_employee"]),
      byMode: lines(j["by_mode"]),
    );
  }
}

class CorporateWalletInfo {
  final int availableMinor;
  final int reservedMinor;
  final bool lowBalance;

  CorporateWalletInfo({this.availableMinor = 0, this.reservedMinor = 0, this.lowBalance = false});

  factory CorporateWalletInfo.fromJson(dynamic json) {
    final j = _map(json);
    return CorporateWalletInfo(
      availableMinor: _int(j["available_minor"]),
      reservedMinor: _int(j["reserved_minor"]),
      lowBalance: j["low_balance"] == true,
    );
  }
}

class CorporateLedgerRow {
  final int id;
  final String type;
  final int amountMinor;
  final String? reason;
  final String? createdAt;

  CorporateLedgerRow({required this.id, this.type = "", this.amountMinor = 0, this.reason, this.createdAt});

  /// Whether this transaction added money to the company balance (shown as +).
  bool get isCredit => const ["deposit", "adjustment_credit", "refund", "reservation_release"].contains(type);

  factory CorporateLedgerRow.fromJson(dynamic json) {
    final j = _map(json);
    return CorporateLedgerRow(
      id: _int(j["id"]),
      type: _str(j["type"]) ?? "",
      amountMinor: _int(j["amount_minor"]),
      reason: _str(j["reason"]),
      createdAt: _str(j["created_at"]),
    );
  }
}

class CorporateFundingInstructions {
  final String reference;
  final List<String> details;
  final String? note;
  final bool configured;

  CorporateFundingInstructions({this.reference = "", this.details = const [], this.note, this.configured = false});

  factory CorporateFundingInstructions.fromJson(dynamic json) {
    final j = _map(json);
    return CorporateFundingInstructions(
      reference: _str(j["reference"]) ?? "",
      details: _list(j["details"]).map((e) => "$e").toList(),
      note: _str(j["note"]),
      configured: j["configured"] == true,
    );
  }
}

class CorporatePaymentNotice {
  final int id;
  final String status;
  final String method;
  final String payerReference;
  final int amountMinor;
  final int? creditedMinor;
  final String? paidOn;
  final bool hasEvidence;
  final String? decisionReason;
  final String? createdAt;

  CorporatePaymentNotice({
    required this.id,
    this.status = "pending",
    this.method = "bank_transfer",
    this.payerReference = "",
    this.amountMinor = 0,
    this.creditedMinor,
    this.paidOn,
    this.hasEvidence = false,
    this.decisionReason,
    this.createdAt,
  });

  bool get isPending => status == "pending";

  factory CorporatePaymentNotice.fromJson(dynamic json) {
    final j = _map(json);
    return CorporatePaymentNotice(
      id: _int(j["id"]),
      status: _str(j["status"]) ?? "pending",
      method: _str(j["method"]) ?? "bank_transfer",
      payerReference: _str(j["payer_reference"]) ?? "",
      amountMinor: _int(j["amount_minor"]),
      creditedMinor: _intOrNull(j["credited_minor"]),
      paidOn: _str(j["paid_on"]),
      hasEvidence: j["has_evidence"] == true,
      decisionReason: _str(j["decision_reason"]),
      createdAt: _str(j["created_at"]),
    );
  }
}
