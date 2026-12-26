import 'dart:io';

import 'package:dio/dio.dart';
import 'package:fuodz/constants/api.dart';
import 'package:fuodz/models/api_response.dart';
import 'package:fuodz/models/corporate_admin.dart';
import 'package:fuodz/requests/corporate.request.dart';
import 'package:fuodz/services/http.service.dart';

/// TENDO CORPORATE — company self-service API (owner, finance / transport admins, managers).
/// Every rule is enforced on the server: role, scope, company status. The app never moves money:
/// it can only send Tendo a payment notice, which Tendo Finance verifies before anything is credited.
class CorporateAdminRequest extends HttpService {
  String _c(int companyId) => "${Api.corporateCompanies}/$companyId";

  dynamic _data(dynamic apiResult, String fallbackError) {
    final r = ApiResponse.fromResponse(apiResult);
    final body = r.body is Map ? Map<String, dynamic>.from(r.body) : <String, dynamic>{};
    if (body["enabled"] == false) throw CorporateDisabledException();
    if (r.allGood && body["success"] != false) return body["data"];
    final errors = body["errors"];
    if (errors is Map && errors.isNotEmpty) {
      final first = errors.values.first;
      throw (first is List && first.isNotEmpty ? first.first : first).toString();
    }
    throw (body["message"] ?? r.message ?? fallbackError).toString();
  }

  Future<Response> put(String url, Map<String, dynamic> body) async {
    try {
      return await dio!.put("$host$url", data: body, options: Options(headers: await getHeaders()));
    } on DioError catch (error) {
      return formatDioExecption(error);
    }
  }

  // ---------------------------------------------------------------- registration and profile

  Future<int> registerCompany(Map<String, dynamic> data) async {
    final d = _data(await post(Api.corporateCompanies, data), "Could not register the company");
    return (d is Map ? (d["id"] as num?)?.toInt() : null) ?? 0;
  }

  Future<void> uploadDocument(int companyId, String type, File file) async {
    final form = FormData.fromMap({"type": type, "document": await MultipartFile.fromFile(file.path)});
    _data(await postWithFiles("${_c(companyId)}/documents", form), "Could not upload the document");
  }

  Future<List<CorporateDocument>> documents(int companyId) async {
    final d = _data(await get("${_c(companyId)}/documents"), "Could not load documents");
    return (d is List ? d : const []).map((e) => CorporateDocument.fromJson(e)).toList();
  }

  Future<CorporateCompanyDetails> company(int companyId) async {
    return CorporateCompanyDetails.fromJson(_data(await get(_c(companyId)), "Could not load the company"));
  }

  Future<void> updateCompany(int companyId, Map<String, dynamic> data) async {
    _data(await patch(_c(companyId), data), "Could not save company details");
  }

  // ---------------------------------------------------------------- structure

  Future<void> addBranch(int companyId, String name, {String? address}) async {
    _data(await post("${_c(companyId)}/branches", {"name": name, "address": address}), "Could not add the branch");
  }

  Future<void> updateBranch(int branchId, Map<String, dynamic> data) async {
    _data(await patch("/corporate/branches/$branchId", data), "Could not save the branch");
  }

  Future<void> addDepartment(int companyId, String name, {int? branchId}) async {
    _data(await post("${_c(companyId)}/departments", {"name": name, "corporate_branch_id": branchId}), "Could not add the department");
  }

  Future<void> updateDepartment(int departmentId, Map<String, dynamic> data) async {
    _data(await patch("/corporate/departments/$departmentId", data), "Could not save the department");
  }

  Future<void> setManager({required bool branch, required int unitId, int? memberId}) async {
    _data(
      await post("/corporate/${branch ? "branches" : "departments"}/$unitId/manager", {"member_id": memberId}),
      "Could not set the manager",
    );
  }

  // ---------------------------------------------------------------- people

  Future<List<CorporateMemberRow>> members(int companyId) async {
    final d = _data(await get("${_c(companyId)}/members"), "Could not load employees");
    return (d is List ? d : const []).map((e) => CorporateMemberRow.fromJson(e)).toList();
  }

  Future<CorporateMemberRow> invite(
    int companyId, {
    required String name,
    required String phone,
    String role = "employee",
    int? branchId,
    int? departmentId,
  }) async {
    final d = _data(
      await post("${_c(companyId)}/members/invite", {
        "invite_name": name,
        "invite_phone": phone,
        "role": role,
        "corporate_branch_id": branchId,
        "corporate_department_id": departmentId,
      }),
      "Could not send the invitation",
    );
    return CorporateMemberRow.fromJson(d);
  }

  Future<void> setRole(int memberId, String role) async {
    _data(await post("/corporate/members/$memberId/role", {"role": role}), "Could not change the role");
  }

  Future<void> place(int memberId, {int? branchId, int? departmentId}) async {
    _data(
      await post("/corporate/members/$memberId/place", {"corporate_branch_id": branchId, "corporate_department_id": departmentId}),
      "Could not move the employee",
    );
  }

  Future<void> setServices(int memberId, List<String>? services) async {
    _data(await post("/corporate/members/$memberId/services", {"service_permissions": services}), "Could not save access");
  }

  Future<void> suspend(int memberId, String reason) async {
    _data(await post("/corporate/members/$memberId/suspend", {"reason": reason}), "Could not suspend");
  }

  Future<void> reinstate(int memberId) async {
    _data(await post("/corporate/members/$memberId/reinstate", {}), "Could not reinstate");
  }

  Future<void> deactivate(int memberId) async {
    _data(await post("/corporate/members/$memberId/deactivate", {}), "Could not remove the employee");
  }

  // ---------------------------------------------------------------- budgets and policy

  Future<List<CorporateBudgetRow>> budgets(int companyId) async {
    final d = _data(await get("${_c(companyId)}/budgets"), "Could not load budgets");
    return (d is List ? d : const []).map((e) => CorporateBudgetRow.fromJson(e)).toList();
  }

  Future<void> createBudget(int companyId, {required String scopeType, int? scopeId, required String period, required String limit, String service = "transport"}) async {
    _data(
      await post("${_c(companyId)}/budgets", {
        "scope_type": scopeType,
        "scope_id": scopeId,
        "service": service,
        "period": period,
        "limit": limit,
      }),
      "Could not save the budget",
    );
  }

  Future<void> updateBudget(int budgetId, {String? limit, bool? isActive}) async {
    final body = <String, dynamic>{};
    if (limit != null) body["limit"] = limit;
    if (isActive != null) body["is_active"] = isActive;
    _data(await patch("/corporate/budgets/$budgetId", body), "Could not save the budget");
  }

  Future<CorporatePolicyRow?> transportPolicy(int companyId) async {
    final d = _data(await get("${_c(companyId)}/policies"), "Could not load the policy");
    final rows = (d is List ? d : const []).where((e) => e is Map && e["service"] == "transport").toList();
    return rows.isEmpty ? null : CorporatePolicyRow.fromJson(rows.first);
  }

  Future<void> saveTransportPolicy(int companyId, Map<String, dynamic> data) async {
    _data(await put("${_c(companyId)}/policies/transport", data), "Could not save the policy");
  }

  // ---------------------------------------------------------------- reports

  Future<CorporateReport> report(int companyId, {String? from, String? to}) async {
    final q = <String, dynamic>{};
    if (from != null) q["from"] = from;
    if (to != null) q["to"] = to;
    return CorporateReport.fromJson(
      _data(await get("${_c(companyId)}/transport/report", queryParameters: q), "Could not load the report"),
    );
  }

  // ---------------------------------------------------------------- wallet and funding (read + notices only)

  Future<CorporateWalletInfo> wallet(int companyId) async {
    return CorporateWalletInfo.fromJson(_data(await get("${_c(companyId)}/wallet"), "Could not load the balance"));
  }

  Future<List<CorporateLedgerRow>> ledger(int companyId) async {
    final d = _data(await get("${_c(companyId)}/ledger"), "Could not load transactions");
    final rows = d is Map ? d["data"] : d;
    return (rows is List ? rows : const []).map((e) => CorporateLedgerRow.fromJson(e)).toList();
  }

  Future<CorporateFundingInstructions> fundingInstructions(int companyId) async {
    return CorporateFundingInstructions.fromJson(
      _data(await get("${_c(companyId)}/funding-instructions"), "Could not load payment instructions"),
    );
  }

  Future<List<CorporatePaymentNotice>> paymentNotices(int companyId) async {
    final d = _data(await get("${_c(companyId)}/payment-notices"), "Could not load payment notices");
    final rows = d is Map ? d["data"] : d;
    return (rows is List ? rows : const []).map((e) => CorporatePaymentNotice.fromJson(e)).toList();
  }

  /// Tell Tendo a payment was made. Nothing is credited until Tendo Finance verifies it.
  Future<CorporatePaymentNotice> sendPaymentNotice(
    int companyId, {
    required String clientKey,
    required String amount,
    required String method,
    required String payerReference,
    String? paidOn,
    String? note,
    File? evidence,
  }) async {
    final map = <String, dynamic>{
      "client_key": clientKey,
      "amount": amount,
      "method": method,
      "payer_reference": payerReference,
      if (paidOn != null) "paid_on": paidOn,
      if (note != null && note.isNotEmpty) "note": note,
    };
    if (evidence != null) map["evidence"] = await MultipartFile.fromFile(evidence.path);
    final d = _data(await postWithFiles("${_c(companyId)}/payment-notices", FormData.fromMap(map)), "Could not send the payment notice");
    return CorporatePaymentNotice.fromJson(d);
  }

  Future<void> withdrawPaymentNotice(int noticeId) async {
    _data(await post("/corporate/payment-notices/$noticeId/withdraw", {}), "Could not withdraw the notice");
  }
}
