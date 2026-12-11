enum CampusRole {
  student('Student'),
  alumni('Alumni'),
  admin('Admin');

  const CampusRole(this.label);
  final String label;
}

enum AccountStatus {
  pendingEmail('Pending Email Verification'),
  pendingReview('Pending Admin Review'),
  needsInformation('Needs Information'),
  active('Active'),
  rejected('Rejected'),
  suspended('Suspended'),
  deactivated('Deactivated');

  const AccountStatus(this.label);
  final String label;
}

enum AccountAccess { member, administrator, limited, denied }

enum AuthorizationFailure { missingIdentity, unknownRole, unknownStatus }

class SessionIdentity {
  SessionIdentity.fromAccount(Map<String, dynamic>? account)
    : role = CampusRole.values
          .where((v) => v.label == account?['category'])
          .firstOrNull,
      status = AccountStatus.values
          .where((v) => v.label == account?['status'])
          .firstOrNull,
      epoch = account?['identityEpoch'] as int? ?? 0,
      missing = account == null;
  final CampusRole? role;
  final AccountStatus? status;
  final int epoch;
  final bool missing;
  AuthorizationFailure? get failure {
    if (missing) return AuthorizationFailure.missingIdentity;
    if (role == null) return AuthorizationFailure.unknownRole;
    if (status == null) return AuthorizationFailure.unknownStatus;
    return null;
  }

  AccountAccess get access {
    if (failure != null) return AccountAccess.denied;
    if (status != AccountStatus.active) return AccountAccess.limited;
    return role == CampusRole.admin
        ? AccountAccess.administrator
        : AccountAccess.member;
  }
}

bool isStudentAddress(String value) => RegExp(
  r"^[a-z0-9!#$%&'*+/=?^_`{|}~-]+(?:\.[a-z0-9!#$%&'*+/=?^_`{|}~-]+)*@student\.riphahsahiwal\.edu\.pk$",
  caseSensitive: false,
).hasMatch(value);
