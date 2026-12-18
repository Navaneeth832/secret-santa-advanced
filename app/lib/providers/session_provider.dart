import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/cognito_auth_service.dart';

class SessionProvider extends ChangeNotifier {
  static const _kAuthSub = 'ss_auth_sub';
  static const _kIdToken = 'ss_id_token';
  static const _kUserName = 'ss_user_name';
  static const _kUserEmail = 'ss_user_email';
  static const _kUserCity = 'ss_user_city';
  static const _kUserRole = 'ss_user_role';
  static const _kAdminSub = 'ss_admin_sub';
  static const _kGroupId = 'ss_group_id';
  static const _kGroupName = 'ss_group_name';
  static const _kBudgetCap = 'ss_budget_cap';
  static const _kExchangeDate = 'ss_exchange_date';
  static const _kGroupStatus = 'ss_group_status';
  static const _kIsKids = 'ss_is_kids';
  static const _kWishlist = 'ss_wishlist';

  final ApiService api;
  final CognitoAuthService cognitoAuth;

  SessionProvider({
    ApiService? apiService,
    CognitoAuthService? cognitoAuthService,
  })  : api = apiService ?? ApiService(),
        cognitoAuth = cognitoAuthService ?? CognitoAuthService();

  bool _isInitialized = false;
  bool _isBusy = false;
  String? _errorMessage;

  String _authSub = '';
  String? _idToken;
  String _userName = '';
  String _userEmail = '';
  String _userCity = '';
  String _userRole = 'MEMBER';
  String _adminSub = '';
  String _groupId = '';
  String _groupName = '';
  String _budgetCap = '';
  String _exchangeDate = '';
  String _groupStatus = '';
  bool _isKidsAccount = false;
  bool _kidsAmbiguous = false;
  List<String> _wishlist = const [];
  List<UserGroup> _userGroups = const [];
  CognitoSendResult? _pendingSendResult;

  int _currentTabIndex = 0;
  bool _isMatchRevealed = false;
  GroupHealth? _groupHealth;
  ConstraintValidation? _constraintValidation;
  MatchResult? _myMatch;

  bool get isInitialized => _isInitialized;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;

  bool get isAuthenticated => _authSub.isNotEmpty;
  bool get hasGroup => _groupId.isNotEmpty;

  /// Checks BOTH currentAuthSub == group.adminSub OR currentRole.toUpperCase() == 'ADMIN'.
  bool get isAdmin {
    if (_userRole.toUpperCase() == 'ADMIN') return true;
    final effectiveAdminSub = _adminSub.isNotEmpty
        ? _adminSub
        : (_groupHealth?.adminSub ?? '');
    return _authSub.isNotEmpty &&
        effectiveAdminSub.isNotEmpty &&
        _authSub == effectiveAdminSub;
  }

  String get authSub => _authSub;
  String? get idToken => _idToken;
  String get userName => _userName;
  String get userEmail => _userEmail;
  String get userCity => _userCity;
  String get userRole => _userRole;
  String get adminSub => _adminSub;
  String get groupId => _groupId;
  String get groupName =>
      (_groupHealth?.groupName.isNotEmpty ?? false)
          ? _groupHealth!.groupName
          : _groupName;
  String get budgetCap =>
      (_groupHealth?.budgetCap.isNotEmpty ?? false)
          ? _groupHealth!.budgetCap
          : _budgetCap;
  String get exchangeDate =>
      (_groupHealth?.exchangeDate.isNotEmpty ?? false)
          ? _groupHealth!.exchangeDate
          : _exchangeDate;
  String get groupStatus => _groupStatus;
  bool get isKidsAccount => _isKidsAccount;
  bool get kidsLoginNeedsGroupCode => _kidsAmbiguous;
  List<String> get wishlist => _wishlist;
  List<UserGroup> get userGroups => _userGroups;
  CognitoSendResult? get pendingSendResult => _pendingSendResult;

  int get currentTabIndex => _currentTabIndex;
  bool get isMatchRevealed => _isMatchRevealed;
  GroupHealth? get groupHealth => _groupHealth;
  ConstraintValidation? get constraintValidation => _constraintValidation;
  MatchResult? get myMatch => _myMatch;

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void resetKidsAmbiguity() {
    if (_kidsAmbiguous) {
      _kidsAmbiguous = false;
      notifyListeners();
    }
  }

  void setTabIndex(int index) {
    if (index != _currentTabIndex) {
      _currentTabIndex = index;
      notifyListeners();
    }
  }

  void revealMatch() {
    _isMatchRevealed = true;
    notifyListeners();
  }

  Future<void> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    _authSub = prefs.getString(_kAuthSub) ?? '';
    _idToken = prefs.getString(_kIdToken);
    api.idToken = _idToken;
    _userName = prefs.getString(_kUserName) ?? '';
    _userEmail = prefs.getString(_kUserEmail) ?? '';
    _userCity = prefs.getString(_kUserCity) ?? '';
    _userRole = prefs.getString(_kUserRole) ?? 'MEMBER';
    _adminSub = prefs.getString(_kAdminSub) ?? '';
    _groupId = prefs.getString(_kGroupId) ?? '';
    _groupName = prefs.getString(_kGroupName) ?? '';
    _budgetCap = prefs.getString(_kBudgetCap) ?? '';
    _exchangeDate = prefs.getString(_kExchangeDate) ?? '';
    _groupStatus = prefs.getString(_kGroupStatus) ?? '';
    _isKidsAccount = prefs.getBool(_kIsKids) ?? false;
    _wishlist = prefs.getStringList(_kWishlist) ?? const [];
    _isInitialized = true;
    notifyListeners();

    if (isAuthenticated) {
      if (hasGroup) {
        await refreshDashboard(silent: true);
        if (!_isKidsAccount) {
          await _refreshUserGroupsSilent();
        }
      } else if (!_isKidsAccount) {
        await _resolveAndSelectUserGroups();
      }
    }
  }

  Future<void> _persistSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAuthSub, _authSub);
    if (_idToken != null && _idToken!.isNotEmpty) {
      await prefs.setString(_kIdToken, _idToken!);
    } else {
      await prefs.remove(_kIdToken);
    }
    await prefs.setString(_kUserName, _userName);
    await prefs.setString(_kUserEmail, _userEmail);
    await prefs.setString(_kUserCity, _userCity);
    await prefs.setString(_kUserRole, _userRole);
    await prefs.setString(_kAdminSub, _adminSub);
    await prefs.setString(_kGroupId, _groupId);
    await prefs.setString(_kGroupName, _groupName);
    await prefs.setString(_kBudgetCap, _budgetCap);
    await prefs.setString(_kExchangeDate, _exchangeDate);
    await prefs.setString(_kGroupStatus, _groupStatus);
    await prefs.setBool(_kIsKids, _isKidsAccount);
    await prefs.setStringList(_kWishlist, _wishlist);
  }

  static String _defaultNameFromEmail(String email) {
    final local = email.trim().split('@').first;
    if (local.isEmpty) return 'Participant';
    final cleaned = local.replaceAll(RegExp(r'[._-]+'), ' ').trim();
    if (cleaned.isEmpty) return 'Participant';
    return cleaned
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase() + part.substring(1))
        .join(' ');
  }

  Future<void> _refreshUserGroupsSilent() async {
    if (_authSub.isEmpty || _isKidsAccount) return;
    try {
      final groups = await api.getUserGroups(authSub: _authSub);
      _userGroups = groups;
      final match = groups.where((g) => g.groupId == _groupId).firstOrNull;
      if (match != null) {
        _applyGroupMetadata(match);
        await _persistSession();
      }
      notifyListeners();
    } catch (_) {
      // Keep cached session if background group list fetch fails.
    }
  }

  Future<void> _resolveAndSelectUserGroups() async {
    if (_authSub.isEmpty || _isKidsAccount) return;
    try {
      final groups = await api.getUserGroups(authSub: _authSub);
      _userGroups = groups;
      if (groups.isNotEmpty) {
        await selectGroup(groups.first, refresh: true);
      } else {
        notifyListeners();
      }
    } catch (_) {
      // Leave groupId empty on error so user can still onboard or retry.
    }
  }

  void _applyGroupMetadata(UserGroup group) {
    _groupId = group.groupId;
    _groupName = group.groupName;
    _budgetCap = group.budgetCap;
    _exchangeDate = group.exchangeDate;
    _groupStatus = group.status;
    _adminSub = group.adminSub;
    _userRole = group.isUserAdmin(_authSub)
        ? 'ADMIN'
        : (group.role.isNotEmpty ? group.role.toUpperCase() : 'MEMBER');
  }

  /// Selects an existing group from `get_user_groups` and opens its dashboard.
  Future<void> selectGroup(UserGroup group, {bool refresh = true}) async {
    _applyGroupMetadata(group);
    _groupHealth = null;
    _constraintValidation = null;
    _myMatch = null;
    _isMatchRevealed = false;
    _currentTabIndex = 0;
    await _persistSession();
    notifyListeners();
    if (refresh) {
      await refreshDashboard(silent: true);
    }
  }

  /// Step 1 of Cognito Email OTP: sends either 8-digit EMAIL_OTP (SIGN_IN)
  /// or 6-digit SignUp/ResendConfirmationCode (SIGN_UP).
  Future<CognitoSendResult?> sendEmailOtp(String email) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await cognitoAuth.sendEmailOtp(email);
      _pendingSendResult = res;
      return res;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Step 2 of Cognito Email OTP: verifies the 6-8 digit code, decodes the
  /// Cognito IdToken JWT, persists the real Cognito `sub` UUID + token, and
  /// fetches `get_user_groups` to auto-route returning users to their dashboard.
  Future<bool> verifyEmailOtp({
    required String email,
    required String code,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final auth = await cognitoAuth.verifyEmailOtp(email, code);
      _authSub = auth.authSub;
      _idToken = auth.idToken;
      api.idToken = auth.idToken;
      _userEmail = auth.email;
      if (_userName.isEmpty) {
        _userName = _defaultNameFromEmail(auth.email);
      }
      _isKidsAccount = false;
      _kidsAmbiguous = false;
      _pendingSendResult = null;
      await _persistSession();
      await _resolveAndSelectUserGroups();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Kids Login: verifies Name + 5-Digit Passkey (with optional Group Code on 409 collision).
  Future<bool> signInWithKids({
    String? groupId,
    required String name,
    required String passkey,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    final cleanGroup = groupId?.trim().toUpperCase();
    final cleanName = name.trim();
    final cleanPasskey = passkey.trim();

    try {
      final result = await api.kidsLogin(
        groupId: (cleanGroup != null && cleanGroup.isNotEmpty)
            ? cleanGroup
            : null,
        name: cleanName,
        passkey: cleanPasskey,
      );
      _authSub = result.authSub;
      _idToken = null;
      api.idToken = null;
      _userName = result.name.isNotEmpty ? result.name : cleanName;
      _userEmail = '';
      _userRole =
          result.role.isNotEmpty ? result.role.toUpperCase() : 'MEMBER';
      _adminSub = '';
      _groupId =
          result.groupId.isNotEmpty ? result.groupId : (cleanGroup ?? '');
      _groupName = '';
      _budgetCap = '';
      _exchangeDate = '';
      _groupStatus = '';
      _isKidsAccount = true;
      _kidsAmbiguous = false;
      _isMatchRevealed = false;
      _currentTabIndex = 0;
      await _persistSession();
      await refreshDashboard(silent: true);
      return true;
    } on ApiException catch (e) {
      if (e.statusCode == 409 || e.ambiguous) {
        _kidsAmbiguous = true;
      }
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Creates a new party, saves groupId & sets role = ADMIN.
  Future<String?> createParty({
    required String adminName,
    required String city,
    required String groupName,
    required String budgetCap,
    required String exchangeDate,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final newGroupId = await api.createGroup(
        authSub: _authSub,
        adminName: adminName.trim(),
        groupName: groupName.trim(),
        budgetCap: budgetCap.trim(),
        exchangeDate: exchangeDate.trim(),
        city: city.trim(),
      );
      _userName = adminName.trim();
      _userCity = city.trim();
      _groupId = newGroupId;
      _groupName = groupName.trim();
      _budgetCap = budgetCap.trim();
      _exchangeDate = exchangeDate.trim();
      _groupStatus = 'OPEN';
      _adminSub = _authSub;
      _userRole = 'ADMIN';
      _groupHealth = null;
      _constraintValidation = null;
      _myMatch = null;
      _isMatchRevealed = false;
      _currentTabIndex = 0;
      await _persistSession();
      await refreshDashboard(silent: true);
      await _refreshUserGroupsSilent();
      return newGroupId;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Joins an existing party, sets role = MEMBER, and loads the dashboard.
  Future<bool> joinParty({
    required String groupId,
    required String name,
    String city = '',
    List<String> wishlist = const [],
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    final cleanGroup = groupId.trim().toUpperCase();
    final cleanName = name.trim();
    final cleanCity = city.trim();

    try {
      final memberSub = await api.joinGroup(
        groupId: cleanGroup,
        authSub: _authSub,
        name: cleanName,
        city: cleanCity,
        wishlist: wishlist,
      );
      if (memberSub.isNotEmpty) {
        _authSub = memberSub;
      }
      _userName = cleanName;
      _userCity = cleanCity;
      _wishlist = wishlist;
      _groupId = cleanGroup;
      _groupName = '';
      _budgetCap = '';
      _exchangeDate = '';
      _groupStatus = '';
      _adminSub = '';
      _userRole = 'MEMBER';
      _groupHealth = null;
      _constraintValidation = null;
      _myMatch = null;
      _isMatchRevealed = false;
      _currentTabIndex = 0;
      await _persistSession();
      await refreshDashboard(silent: true);
      await _refreshUserGroupsSilent();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Refreshes group health, constraint feasibility, and the user's own match.
  Future<void> refreshDashboard({bool silent = false}) async {
    if (!hasGroup || !isAuthenticated) return;
    if (!silent) {
      _isBusy = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final healthFuture = api.getHealth(groupId: _groupId);
      final validationFuture = api.validateConstraints(groupId: _groupId);
      final matchFuture = api
          .getMyMatch(groupId: _groupId, authSub: _authSub)
          .catchError((_) => null);

      final results = await Future.wait([
        healthFuture,
        validationFuture,
        matchFuture,
      ]);

      final health = results[0] as GroupHealth;
      final validation = results[1] as ConstraintValidation;
      final match = results[2] as MatchResult?;

      _groupHealth = health;
      _constraintValidation = validation;
      _myMatch = match;

      if (health.groupName.isNotEmpty) _groupName = health.groupName;
      if (health.budgetCap.isNotEmpty) _budgetCap = health.budgetCap;
      if (health.exchangeDate.isNotEmpty) _exchangeDate = health.exchangeDate;
      if (health.adminSub.isNotEmpty) _adminSub = health.adminSub;

      var roleUpdated = false;
      for (final m in health.members) {
        if (m.sub == _authSub) {
          if (m.role.isNotEmpty) {
            _userRole = m.role.toUpperCase();
            roleUpdated = true;
          }
          if (m.name.isNotEmpty) {
            _userName = m.name;
          }
          break;
        }
      }
      if (_adminSub.isNotEmpty && _authSub == _adminSub) {
        _userRole = 'ADMIN';
        roleUpdated = true;
      }
      if (roleUpdated || health.groupName.isNotEmpty) {
        await _persistSession();
      }
    } catch (e) {
      if (!silent) {
        _errorMessage = e.toString();
      }
    } finally {
      if (!silent) {
        _isBusy = false;
      }
      notifyListeners();
    }
  }

  /// Admin: adds an exclusion rule and re-validates the graph.
  Future<bool> addExclusionRule({
    required String giverSub,
    required String receiverSub,
    required bool mutual,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await api.addConstraint(
        groupId: _groupId,
        giverSub: giverSub,
        receiverSub: receiverSub,
        mutual: mutual,
      );
      await refreshDashboard(silent: true);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Admin: removes an exclusion rule and refreshes dashboard state.
  Future<bool> removeExclusionRule({
    required String giverSub,
    required String receiverSub,
    required bool mutual,
  }) async {
    _errorMessage = null;
    try {
      await api.removeConstraint(
        groupId: _groupId,
        authSub: _authSub,
        giverSub: giverSub,
        receiverSub: receiverSub,
        mutual: mutual,
      );
      await refreshDashboard(silent: true);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Admin: runs the Secret Santa draw.
  Future<int?> runSecretSantaDraw() async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await api.runDraw(groupId: _groupId);
      await refreshDashboard(silent: true);
      return created;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Participant: toggles gift purchased state.
  Future<bool> toggleGiftPurchased(bool purchased) async {
    final previous = _myMatch;
    if (previous != null) {
      _myMatch = previous.copyWith(purchased: purchased);
      notifyListeners();
    }

    try {
      await api.markPurchased(
        groupId: _groupId,
        authSub: _authSub,
        purchased: purchased,
      );
      await refreshDashboard(silent: true);
      return true;
    } catch (e) {
      _myMatch = previous;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Updates the user's own wishlist locally and syncs to the group if possible.
  Future<void> updateWishlist(List<String> items) async {
    _wishlist = items;
    await _persistSession();
    notifyListeners();

    if (hasGroup && _userName.isNotEmpty) {
      try {
        await api.joinGroup(
          groupId: _groupId,
          authSub: _authSub,
          name: _userName,
          city: _userCity,
          wishlist: items,
        );
        await refreshDashboard(silent: true);
      } catch (_) {
        // Group may already be drawn; local wishlist update still preserved.
      }
    }
  }

  /// Leaves the exchange via handle_dropout, then clears the active group.
  Future<bool> leaveExchange() async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final leftGroupId = _groupId;
      await api.handleDropout(groupId: leftGroupId, authSub: _authSub);
      _userGroups = _userGroups.where((g) => g.groupId != leftGroupId).toList();
      _groupId = '';
      _groupName = '';
      _budgetCap = '';
      _exchangeDate = '';
      _groupStatus = '';
      _adminSub = '';
      _userRole = 'MEMBER';
      _groupHealth = null;
      _constraintValidation = null;
      _myMatch = null;
      _isMatchRevealed = false;
      _currentTabIndex = 0;
      await _persistSession();
      if (_userGroups.isNotEmpty) {
        await selectGroup(_userGroups.first, refresh: true);
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Signs out completely and clears persisted session.
  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAuthSub);
    await prefs.remove(_kIdToken);
    await prefs.remove(_kUserName);
    await prefs.remove(_kUserEmail);
    await prefs.remove(_kUserCity);
    await prefs.remove(_kUserRole);
    await prefs.remove(_kAdminSub);
    await prefs.remove(_kGroupId);
    await prefs.remove(_kGroupName);
    await prefs.remove(_kBudgetCap);
    await prefs.remove(_kExchangeDate);
    await prefs.remove(_kGroupStatus);
    await prefs.remove(_kIsKids);
    await prefs.remove(_kWishlist);

    _authSub = '';
    _idToken = null;
    api.idToken = null;
    cognitoAuth.reset();
    _pendingSendResult = null;
    _userName = '';
    _userEmail = '';
    _userCity = '';
    _userRole = 'MEMBER';
    _adminSub = '';
    _groupId = '';
    _groupName = '';
    _budgetCap = '';
    _exchangeDate = '';
    _groupStatus = '';
    _isKidsAccount = false;
    _kidsAmbiguous = false;
    _wishlist = const [];
    _userGroups = const [];
    _groupHealth = null;
    _constraintValidation = null;
    _myMatch = null;
    _isMatchRevealed = false;
    _currentTabIndex = 0;
    _errorMessage = null;
    notifyListeners();
  }
}
