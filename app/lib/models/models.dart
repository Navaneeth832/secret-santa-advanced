// Data models for the Secret Santa+ AWS Lambda API and persisted session.

class GroupMember {
  final String sub;
  final String name;
  final String role;

  const GroupMember({
    required this.sub,
    required this.name,
    required this.role,
  });

  factory GroupMember.fromJson(Map<String, dynamic> json) {
    return GroupMember(
      sub: (json['sub'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      role: (json['role'] ?? 'MEMBER').toString(),
    );
  }

  String get initial =>
      name.trim().isNotEmpty ? name.trim().substring(0, 1).toUpperCase() : '?';

  bool get isAdmin => role.toUpperCase() == 'ADMIN';
}

class ExclusionEdge {
  final String from;
  final String to;

  const ExclusionEdge({
    required this.from,
    required this.to,
  });

  factory ExclusionEdge.fromJson(Map<String, dynamic> json) {
    return ExclusionEdge(
      from: (json['from'] ?? '').toString(),
      to: (json['to'] ?? '').toString(),
    );
  }
}

class UserGroup {
  final String groupId;
  final String groupName;
  final String budgetCap;
  final String exchangeDate;
  final String status;
  final String adminSub;
  final String role;

  const UserGroup({
    required this.groupId,
    required this.groupName,
    required this.budgetCap,
    required this.exchangeDate,
    required this.status,
    required this.adminSub,
    required this.role,
  });

  factory UserGroup.fromJson(Map<String, dynamic> json) {
    return UserGroup(
      groupId: (json['group_id'] ?? '').toString(),
      groupName: (json['group_name'] ?? '').toString(),
      budgetCap: (json['budget_cap'] ?? '').toString(),
      exchangeDate: (json['exchange_date'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      adminSub: (json['admin_sub'] ?? '').toString(),
      role: (json['role'] ?? 'MEMBER').toString(),
    );
  }

  bool isUserAdmin(String currentAuthSub) {
    if (role.toUpperCase() == 'ADMIN') return true;
    return currentAuthSub.isNotEmpty &&
        adminSub.isNotEmpty &&
        currentAuthSub == adminSub;
  }
}

class GroupHealth {
  final String groupName;
  final String budgetCap;
  final String exchangeDate;
  final String adminSub;
  final int totalParticipants;
  final int wishlistsReady;
  final int exclusionsCount;
  final int giftsPurchased;
  final int reassignmentsCount;
  final bool drawActive;
  final List<GroupMember> members;
  final List<ExclusionEdge> exclusions;

  const GroupHealth({
    required this.groupName,
    required this.budgetCap,
    required this.exchangeDate,
    this.adminSub = '',
    required this.totalParticipants,
    required this.wishlistsReady,
    required this.exclusionsCount,
    required this.giftsPurchased,
    required this.reassignmentsCount,
    required this.drawActive,
    required this.members,
    required this.exclusions,
  });

  factory GroupHealth.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['members'] as List<dynamic>? ?? const [];
    final rawExclusions = json['exclusions'] as List<dynamic>? ?? const [];

    return GroupHealth(
      groupName: (json['group_name'] ?? '').toString(),
      budgetCap: (json['budget_cap'] ?? '').toString(),
      exchangeDate: (json['exchange_date'] ?? '').toString(),
      adminSub: (json['admin_sub'] ?? '').toString(),
      totalParticipants: _parseInt(json['total_participants']),
      wishlistsReady: _parseInt(json['wishlists_ready']),
      exclusionsCount: _parseInt(json['exclusions_count']),
      giftsPurchased: _parseInt(json['gifts_purchased']),
      reassignmentsCount: _parseInt(
        json['reassignments_count'] ?? json['reassigned_count'],
      ),
      drawActive: json['draw_active'] == true,
      members: rawMembers
          .whereType<Map<String, dynamic>>()
          .map(GroupMember.fromJson)
          .toList(),
      exclusions: rawExclusions
          .whereType<Map<String, dynamic>>()
          .map(ExclusionEdge.fromJson)
          .toList(),
    );
  }
}

class ConstraintValidation {
  final bool feasible;
  final String? conflict;

  const ConstraintValidation({
    required this.feasible,
    this.conflict,
  });

  factory ConstraintValidation.fromJson(Map<String, dynamic> json) {
    final rawConflict = json['conflict'];
    final conflictText = rawConflict?.toString().trim();
    return ConstraintValidation(
      feasible: json['feasible'] == true,
      conflict: (conflictText == null || conflictText.isEmpty) ? null : conflictText,
    );
  }
}

class MatchResult {
  final String receiverName;
  final String receiverCity;
  final List<String> wishlist;
  final bool purchased;
  final bool reassigned;

  const MatchResult({
    required this.receiverName,
    required this.receiverCity,
    required this.wishlist,
    required this.purchased,
    required this.reassigned,
  });

  factory MatchResult.fromJson(Map<String, dynamic> json) {
    final rawWishlist = json['wishlist'] as List<dynamic>? ?? const [];
    final parsedWishlist = rawWishlist.map((item) {
      if (item is Map<String, dynamic>) {
        final title = (item['title'] ?? item['name'] ?? item['item'] ?? '').toString();
        final note = (item['note'] ?? item['subtitle'] ?? '').toString();
        if (title.isNotEmpty && note.isNotEmpty) return '$title — $note';
        return title.isNotEmpty ? title : item.toString();
      }
      return item.toString();
    }).where((e) => e.trim().isNotEmpty).toList();

    return MatchResult(
      receiverName: (json['receiver_name'] ?? '').toString(),
      receiverCity: (json['receiver_city'] ?? '').toString(),
      wishlist: parsedWishlist,
      purchased: json['purchased'] == true,
      reassigned: json['reassigned'] == true,
    );
  }

  MatchResult copyWith({
    String? receiverName,
    String? receiverCity,
    List<String>? wishlist,
    bool? purchased,
    bool? reassigned,
  }) {
    return MatchResult(
      receiverName: receiverName ?? this.receiverName,
      receiverCity: receiverCity ?? this.receiverCity,
      wishlist: wishlist ?? this.wishlist,
      purchased: purchased ?? this.purchased,
      reassigned: reassigned ?? this.reassigned,
    );
  }

  String get receiverInitial => receiverName.trim().isNotEmpty
      ? receiverName.trim().substring(0, 1).toUpperCase()
      : '?';
}

class KidsLoginResult {
  final bool authenticated;
  final String authSub;
  final String groupId;
  final String name;
  final String role;

  const KidsLoginResult({
    required this.authenticated,
    required this.authSub,
    required this.groupId,
    required this.name,
    required this.role,
  });

  factory KidsLoginResult.fromJson(Map<String, dynamic> json) {
    return KidsLoginResult(
      authenticated: json['authenticated'] == true,
      authSub: (json['auth_sub'] ?? '').toString(),
      groupId: (json['group_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      role: (json['role'] ?? 'MEMBER').toString(),
    );
  }
}

class ExclusionRuleDisplay {
  final String giverSub;
  final String receiverSub;
  final String giverName;
  final String receiverName;
  final bool mutual;

  const ExclusionRuleDisplay({
    required this.giverSub,
    required this.receiverSub,
    required this.giverName,
    required this.receiverName,
    required this.mutual,
  });

  String get key => '$giverSub->$receiverSub:${mutual ? 'M' : 'O'}';

  /// Deduplicates directed edges into displayable mutual (`⇄`) and one-way (`→`)
  /// rules while resolving member display names from [members].
  static List<ExclusionRuleDisplay> buildList({
    required List<GroupMember> members,
    required List<ExclusionEdge> exclusions,
  }) {
    final bySub = <String, GroupMember>{};
    final byLowerName = <String, GroupMember>{};
    for (final m in members) {
      bySub[m.sub] = m;
      byLowerName[m.name.toLowerCase()] = m;
    }

    GroupMember? resolve(String raw) =>
        bySub[raw] ?? byLowerName[raw.toLowerCase()];

    final normalized = <({String fromSub, String toSub, String fromName, String toName})>[];
    final directedSet = <String>{};

    for (final edge in exclusions) {
      final fromMember = resolve(edge.from);
      final toMember = resolve(edge.to);
      final fromSub = fromMember?.sub ?? edge.from;
      final toSub = toMember?.sub ?? edge.to;
      if (fromSub.isEmpty || toSub.isEmpty || fromSub == toSub) continue;

      final fromName = fromMember?.name ?? 'Participant';
      final toName = toMember?.name ?? 'Participant';
      directedSet.add('$fromSub:::$toSub');
      normalized.add((
        fromSub: fromSub,
        toSub: toSub,
        fromName: fromName,
        toName: toName,
      ));
    }

    final seen = <String>{};
    final result = <ExclusionRuleDisplay>[];
    for (final item in normalized) {
      final reverseExists = directedSet.contains('${item.toSub}:::${item.fromSub}');
      if (reverseExists) {
        final pairKey = item.fromSub.compareTo(item.toSub) <= 0
            ? '${item.fromSub}:::${item.toSub}'
            : '${item.toSub}:::${item.fromSub}';
        if (!seen.add('M:$pairKey')) continue;
        result.add(ExclusionRuleDisplay(
          giverSub: item.fromSub,
          receiverSub: item.toSub,
          giverName: item.fromName,
          receiverName: item.toName,
          mutual: true,
        ));
      } else {
        final dirKey = 'O:${item.fromSub}:::${item.toSub}';
        if (!seen.add(dirKey)) continue;
        result.add(ExclusionRuleDisplay(
          giverSub: item.fromSub,
          receiverSub: item.toSub,
          giverName: item.fromName,
          receiverName: item.toName,
          mutual: false,
        ));
      }
    }
    return result;
  }
}

int _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}
