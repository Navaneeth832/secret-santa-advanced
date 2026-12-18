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

class GroupHealth {
  final String groupName;
  final String budgetCap;
  final String exchangeDate;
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
  final String name;

  const KidsLoginResult({
    required this.authenticated,
    required this.authSub,
    required this.name,
  });

  factory KidsLoginResult.fromJson(Map<String, dynamic> json) {
    return KidsLoginResult(
      authenticated: json['authenticated'] == true,
      authSub: (json['auth_sub'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
    );
  }
}

int _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}
