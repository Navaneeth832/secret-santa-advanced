import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/models.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool ambiguous;

  const ApiException(
    this.message, {
    this.statusCode,
    this.ambiguous = false,
  });

  @override
  String toString() => message;
}

class ApiService {
  static const String endpointUrl =
      'https://olfm4efndbi6yruyggovr3ro7y0vwosz.lambda-url.eu-north-1.on.aws/';

  final http.Client _client;
  final Uri _uri;
  String? idToken;

  ApiService({http.Client? client, String? baseUrl, this.idToken})
      : _client = client ?? http.Client(),
        _uri = Uri.parse(baseUrl ?? endpointUrl);

  Future<Map<String, dynamic>> _post(
    Map<String, dynamic> payload, {
    bool allowNotFoundNull = false,
  }) async {
    late http.Response response;
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    final token = idToken?.trim();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    try {
      response = await _client
          .post(
            _uri,
            headers: headers,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      throw ApiException('Network error: Unable to reach Secret Santa+ server ($e)');
    }

    if (allowNotFoundNull && response.statusCode == 404) {
      return const {'__not_found': true};
    }

    Map<String, dynamic> decoded = const {};
    if (response.body.trim().isNotEmpty) {
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } catch (_) {
        if (response.statusCode >= 400) {
          throw ApiException(
            'Server error (${response.statusCode}): ${response.body}',
            statusCode: response.statusCode,
          );
        }
      }
    }

    if (response.statusCode >= 400) {
      final isAmbiguous = decoded['ambiguous'] == true;
      final errMsg = decoded['error'] ??
          decoded['message'] ??
          (isAmbiguous
              ? 'Multiple profiles matched. Please enter your Party Code.'
              : 'Request failed (${response.statusCode})');
      throw ApiException(
        errMsg.toString(),
        statusCode: response.statusCode,
        ambiguous: isAmbiguous,
      );
    }

    if (decoded.containsKey('error') && decoded['error'] != null) {
      throw ApiException(
        decoded['error'].toString(),
        statusCode: response.statusCode,
      );
    }

    return decoded;
  }

  /// 1. create_group
  Future<String> createGroup({
    required String authSub,
    required String adminName,
    required String groupName,
    required String budgetCap,
    required String exchangeDate,
    required String city,
  }) async {
    final data = await _post({
      'action': 'create_group',
      'auth_sub': authSub,
      'admin_name': adminName,
      'group_name': groupName,
      'budget_cap': budgetCap,
      'exchange_date': exchangeDate,
      'city': city,
    });
    final groupId = (data['group_id'] ?? '').toString();
    if (groupId.isEmpty) {
      throw const ApiException('Server did not return a group_id.');
    }
    return groupId;
  }

  /// 2. join_group
  Future<String> joinGroup({
    required String groupId,
    required String authSub,
    required String name,
    String city = '',
    List<String> wishlist = const [],
  }) async {
    final data = await _post({
      'action': 'join_group',
      'group_id': groupId,
      'auth_sub': authSub,
      'name': name,
      'city': city.trim(),
      'wishlist': wishlist,
    });
    return (data['member_sub'] ?? authSub).toString();
  }

  /// 3. kids_login
  Future<KidsLoginResult> kidsLogin({
    String? groupId,
    required String name,
    required String passkey,
  }) async {
    final payload = <String, dynamic>{
      'action': 'kids_login',
      'name': name,
      'passkey': passkey,
    };
    final cleanGroup = groupId?.trim().toUpperCase();
    if (cleanGroup != null && cleanGroup.isNotEmpty) {
      payload['group_id'] = cleanGroup;
    }

    final data = await _post(payload);
    final result = KidsLoginResult.fromJson(data);
    if (!result.authenticated || result.authSub.isEmpty) {
      throw const ApiException('Name or 5-digit passkey did not match.');
    }
    return result;
  }

  /// 3b. get_user_groups
  Future<List<UserGroup>> getUserGroups({required String authSub}) async {
    final data = await _post({
      'action': 'get_user_groups',
      'auth_sub': authSub,
    });
    final rawGroups = data['groups'] as List<dynamic>? ?? const [];
    return rawGroups
        .whereType<Map<String, dynamic>>()
        .map(UserGroup.fromJson)
        .where((g) => g.groupId.isNotEmpty)
        .toList();
  }

  /// 4. add_constraint
  Future<void> addConstraint({
    required String groupId,
    required String giverSub,
    required String receiverSub,
    required bool mutual,
  }) async {
    await _post({
      'action': 'add_constraint',
      'group_id': groupId,
      'giver_sub': giverSub,
      'receiver_sub': receiverSub,
      'mutual': mutual,
    });
  }

  /// 4b. remove_constraint
  Future<void> removeConstraint({
    required String groupId,
    required String authSub,
    required String giverSub,
    required String receiverSub,
    required bool mutual,
  }) async {
    await _post({
      'action': 'remove_constraint',
      'group_id': groupId,
      'auth_sub': authSub,
      'giver_sub': giverSub,
      'receiver_sub': receiverSub,
      'mutual': mutual,
    });
  }

  /// 5. validate_constraints
  Future<ConstraintValidation> validateConstraints({
    required String groupId,
  }) async {
    final data = await _post({
      'action': 'validate_constraints',
      'group_id': groupId,
    });
    return ConstraintValidation.fromJson(data);
  }

  /// 6. run_draw
  Future<int> runDraw({required String groupId}) async {
    final data = await _post({
      'action': 'run_draw',
      'group_id': groupId,
    });
    final rawCount = data['assignments_created'];
    if (rawCount is int) return rawCount;
    if (rawCount is num) return rawCount.toInt();
    return int.tryParse(rawCount?.toString() ?? '') ?? 0;
  }

  /// 7. handle_dropout
  Future<int> handleDropout({
    required String groupId,
    required String authSub,
  }) async {
    final data = await _post({
      'action': 'handle_dropout',
      'group_id': groupId,
      'auth_sub': authSub,
    });
    final rawCount = data['affected_count'];
    if (rawCount is int) return rawCount;
    if (rawCount is num) return rawCount.toInt();
    return int.tryParse(rawCount?.toString() ?? '') ?? 0;
  }

  /// 8. get_my_match
  Future<MatchResult?> getMyMatch({
    required String groupId,
    required String authSub,
  }) async {
    final data = await _post(
      {
        'action': 'get_my_match',
        'group_id': groupId,
        'auth_sub': authSub,
      },
      allowNotFoundNull: true,
    );
    if (data['__not_found'] == true) {
      return null;
    }
    return MatchResult.fromJson(data);
  }

  /// 9. mark_purchased
  Future<void> markPurchased({
    required String groupId,
    required String authSub,
    required bool purchased,
  }) async {
    await _post({
      'action': 'mark_purchased',
      'group_id': groupId,
      'auth_sub': authSub,
      'purchased': purchased,
    });
  }

  /// 10. get_health
  Future<GroupHealth> getHealth({required String groupId}) async {
    final data = await _post({
      'action': 'get_health',
      'group_id': groupId,
    });
    return GroupHealth.fromJson(data);
  }
}
