/// Modelos de sesión que reflejan la respuesta real de Laravel:
/// `POST /auth/login` devuelve `token`, `user`, `memberships` y `GET /auth/me`
/// agrega `context` con la sucursal y los permisos efectivos.
library;

class PoslyUser {
  const PoslyUser({
    required this.id,
    required this.name,
    this.email,
    this.phone,
    this.avatar,
    this.status,
  });

  final String id;
  final String name;
  final String? email;
  final String? phone;
  final String? avatar;
  final String? status;

  factory PoslyUser.fromJson(Map<String, dynamic> json) {
    return PoslyUser(
      id: _id(json['id']),
      name: _text(json['name']) ?? '',
      email: _text(json['email']),
      phone: _text(json['phone']),
      avatar: _text(json['avatar']),
      status: _text(json['status']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'avatar': avatar,
    'status': status,
  };
}

class PoslyBusiness {
  const PoslyBusiness({
    required this.id,
    required this.tradeName,
    this.legalName,
    this.currency,
    this.timezone,
    this.status,
  });

  final String id;
  final String tradeName;
  final String? legalName;
  final String? currency;
  final String? timezone;
  final String? status;

  factory PoslyBusiness.fromJson(Map<String, dynamic> json) {
    return PoslyBusiness(
      id: _id(json['id']),
      tradeName:
          _text(json['trade_name']) ?? _text(json['legal_name']) ?? 'Negocio',
      legalName: _text(json['legal_name']),
      currency: _text(json['currency']),
      timezone: _text(json['timezone']),
      status: _text(json['status']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'trade_name': tradeName,
    'legal_name': legalName,
    'currency': currency,
    'timezone': timezone,
    'status': status,
  };
}

class PoslyBranch {
  const PoslyBranch({
    required this.id,
    required this.name,
    this.code,
    this.status,
  });

  final String id;
  final String name;
  final String? code;
  final String? status;

  factory PoslyBranch.fromJson(Map<String, dynamic> json) {
    return PoslyBranch(
      id: _id(json['id']),
      name: _text(json['name']) ?? _text(json['code']) ?? 'Sucursal',
      code: _text(json['code']),
      status: _text(json['status']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'code': code,
    'status': status,
  };
}

class PoslyMembership {
  const PoslyMembership({
    required this.id,
    this.type,
    this.business,
    this.branches = const <PoslyBranch>[],
  });

  final String id;
  final String? type;
  final PoslyBusiness? business;
  final List<PoslyBranch> branches;

  factory PoslyMembership.fromJson(Map<String, dynamic> json) {
    final business = json['business'];
    final branches = json['branches'];
    return PoslyMembership(
      id: _id(json['membership_id'] ?? json['id']),
      type: _text(json['membership_type']),
      business: business is Map<String, dynamic>
          ? PoslyBusiness.fromJson(business)
          : null,
      branches: branches is List
          ? [
              for (final branch in branches)
                if (branch is Map<String, dynamic>)
                  PoslyBranch.fromJson(branch),
            ]
          : const <PoslyBranch>[],
    );
  }

  Map<String, dynamic> toJson() => {
    'membership_id': id,
    'membership_type': type,
    'business': business?.toJson(),
    'branches': [for (final branch in branches) branch.toJson()],
  };
}

class AuthResult {
  const AuthResult({
    required this.token,
    this.tokenType = 'Bearer',
    this.name,
    this.user,
    this.memberships = const <PoslyMembership>[],
    this.permissions = const <String>{},
    this.activeBusinessId,
    this.activeBranchId,
  });

  final String token;
  final String tokenType;
  final String? name;
  final PoslyUser? user;
  final List<PoslyMembership> memberships;
  final Set<String> permissions;
  final String? activeBusinessId;
  final String? activeBranchId;

  PoslyMembership? get activeMembership {
    for (final membership in memberships) {
      if (membership.id == activeBusinessId ||
          membership.business?.id == activeBusinessId) {
        return membership;
      }
    }
    return memberships.isEmpty ? null : memberships.first;
  }

  PoslyBusiness? get activeBusiness {
    final membership = activeMembership;
    if (membership?.business != null) return membership!.business;
    for (final candidate in memberships) {
      if (candidate.business != null) return candidate.business;
    }
    return null;
  }

  PoslyBranch? get activeBranch {
    final membership = activeMembership;
    if (membership == null || membership.branches.isEmpty) return null;
    for (final branch in membership.branches) {
      if (branch.id == activeBranchId) return branch;
    }
    return membership.branches.first;
  }

  AuthResult copyWith({
    String? token,
    String? name,
    PoslyUser? user,
    List<PoslyMembership>? memberships,
    Set<String>? permissions,
    String? activeBusinessId,
    String? activeBranchId,
  }) {
    return AuthResult(
      token: token ?? this.token,
      tokenType: tokenType,
      name: name ?? this.name,
      user: user ?? this.user,
      memberships: memberships ?? this.memberships,
      permissions: permissions ?? this.permissions,
      activeBusinessId: activeBusinessId ?? this.activeBusinessId,
      activeBranchId: activeBranchId ?? this.activeBranchId,
    );
  }

  factory AuthResult.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    final memberships = json['memberships'];
    final permissions = json['permissions'];
    return AuthResult(
      token: _id(json['token']),
      tokenType: _text(json['token_type']) ?? 'Bearer',
      name: _text(json['name']),
      user: user is Map<String, dynamic> ? PoslyUser.fromJson(user) : null,
      memberships: memberships is List
          ? [
              for (final membership in memberships)
                if (membership is Map<String, dynamic>)
                  PoslyMembership.fromJson(membership),
            ]
          : const <PoslyMembership>[],
      permissions: permissions is List
          ? {
              for (final permission in permissions)
                if (permission is String) permission,
            }
          : const <String>{},
      activeBusinessId: _text(json['active_business_id']),
      activeBranchId: _text(json['active_branch_id']),
    );
  }

  Map<String, dynamic> toJson() => {
    'token': token,
    'token_type': tokenType,
    'name': name,
    'user': user?.toJson(),
    'memberships': [for (final membership in memberships) membership.toJson()],
    'permissions': permissions.toList(),
    'active_business_id': activeBusinessId,
    'active_branch_id': activeBranchId,
  };
}

String _id(dynamic value) {
  if (value == null) return '';
  return value.toString();
}

String? _text(dynamic value) {
  if (value is! String || value.trim().isEmpty) return null;
  return value;
}
