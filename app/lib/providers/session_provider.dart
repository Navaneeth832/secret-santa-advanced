import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/api_service.dart';

class SessionProvider extends ChangeNotifier {
  static const _kAuthSub = 'ss_auth_sub';
  static const _kUserName = 'ss_user_name';
  static const _kUserEmail = 'ss_user_email';
  static const _kUserCity = 'ss_user_city';
  static const _kUserRole = 'ss_user_role';
  static const _kGroupId = 'ss_group_id';
  static const _kIsKids = 'ss_is_kids';
  static const _kWishlist = 'ss_wishlist';
  static const _kDob = 'ss_dob';

  final ApiService api;

  SessionProvider({ApiService? apiService}) : api = apiService ?? ApiService();

  bool _isInitialized = false;
  bool _isBusy = false;
  String? _errorMessage;

  String _authSub = '';
  String _userName = '';
  String _userEmail = '';
  String _userCity = '';
  String _userRole = 'MEMBER';
  String _groupId = '';
  bool _isKidsAccount = false;
  List<String> _wishlist = const [];
  String? _dob;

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
  bool get isAdmin => _userRole.toUpperCase() == 'ADMIN';

  String get authSub => _authSub;
  String get userName => _userName;
  String get userEmail => _userEmail;
  String get userCity => _userCity;
  String get userRole => _userRole;
  String get groupId => _groupId;
  bool get isKidsAccount => _isKidsAccount;
  List<String> get wishlist => _wishlist;
  String? get dob => _dob;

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
    _userName = prefs.getString(_kUserName) ?? '';
    _userEmail = prefs.getString(_kUserEmail) ?? '';
    _userCity = prefs.getString(_kUserCity) ?? '';
    _userRole = prefs.getString(_kUserRole) ?? 'MEMBER';
    _groupId = prefs.getString(_kGroupId) ?? '';
    _isKidsAccount = prefs.getBool(_kIsKids) ?? false;
    _wishlist = prefs.getStringList(_kWishlist) ?? const [];
    _dob = prefs.getString(_kDob);
    _isInitialized = true;
    notifyListeners();

    if (isAuthenticated && hasGroup) {
      await refreshDashboard(silent: true);
    }
  }

  Future<void> _persistSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAuthSub, _authSub);
    await prefs.setString(_kUserName, _userName);
    await prefs.setString(_kUserEmail, _userEmail);
    await prefs.setString(_kUserCity, _userCity);
    await prefs.setString(_kUserRole, _userRole);
    await prefs.setString(_kGroupId, _groupId);
    await prefs.setBool(_kIsKids, _isKidsAccount);
    await prefs.setStringList(_kWishlist, _wishlist);
    if (_dob != null && _dob!.isNotEmpty) {
      await prefs.setString(_kDob, _dob!);
    } else {
      await prefs.remove(_kDob);
    }
  }

  /// Derives a clean, deterministic `auth_sub` from the verified email address.
  static String deriveAuthSubFromEmail(String email) {
    final normalized = email.trim().toLowerCase();
    final safe = normalized.replaceAll(RegExp(r'[^a-z0-9]'), '_');
    return 'usr_$safe';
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

  /// Email Login: modular dev-mode OTP verification with Cognito hook.
  Future<bool> signInWithEmail({
    required String email,
    required String otpCode,
  }) async {
    _errorMessage = null;
    final cleanEmail = email.trim().toLowerCase();
    final cleanOtp = otpCode.trim();

    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      _errorMessage = 'Please enter a valid email address.';
      notifyListeners();
      return false;
    }
    if (!RegExp(r'^\d{6}$').hasMatch(cleanOtp)) {
      _errorMessage = 'Please enter a 6-digit verification code.';
      notifyListeners();
      return false;
    }

    // TODO: Wire Amazon Cognito passwordless custom auth challenge / OTP verification here.
    _authSub = deriveAuthSubFromEmail(cleanEmail);
    _userEmail = cleanEmail;
    if (_userName.isEmpty) {
      _userName = _defaultNameFromEmail(cleanEmail);
    }
    _isKidsAccount = false;
    await _persistSession();
    notifyListeners();
    return true;
  }

  /// Kids Login: verifies Name + DOB against the live Lambda family roster.
  Future<bool> signInWithKids({
    required String groupId,
    required String name,
    required String dob,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    final cleanGroup = groupId.trim().toUpperCase();
    final cleanName = name.trim();
    final cleanDob = dob.trim().replaceAll(' ', '');

    try {
      final result = await api.kidsLogin(
        groupId: cleanGroup,
        name: cleanName,
        dob: cleanDob,
      );
      _authSub = result.authSub;
      _userName = result.name.isNotEmpty ? result.name : cleanName;
      _userEmail = '';
      _userRole = 'MEMBER';
      _groupId = cleanGroup;
      _isKidsAccount = true;
      _dob = cleanDob;
      _isMatchRevealed = false;
      _currentTabIndex = 0;
      await _persistSession();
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
      _userRole = 'ADMIN';
      _isMatchRevealed = false;
      _currentTabIndex = 0;
      await _persistSession();
      await refreshDashboard(silent: true);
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
    required String city,
    required List<String> wishlist,
    String? dob,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    final cleanGroup = groupId.trim().toUpperCase();
    final cleanName = name.trim();
    final cleanCity = city.trim();
    final cleanDob = dob?.trim().replaceAll(' ', '');

    try {
      final memberSub = await api.joinGroup(
        groupId: cleanGroup,
        authSub: _authSub,
        name: cleanName,
        city: cleanCity,
        wishlist: wishlist,
        dob: cleanDob,
      );
      if (memberSub.isNotEmpty) {
        _authSub = memberSub;
      }
      _userName = cleanName;
      _userCity = cleanCity;
      _wishlist = wishlist;
      _dob = (cleanDob != null && cleanDob.isNotEmpty) ? cleanDob : _dob;
      _groupId = cleanGroup;
      _userRole = 'MEMBER';
      _isMatchRevealed = false;
      _currentTabIndex = 0;
      await _persistSession();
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

      // Sync role from live roster if present (preserves ADMIN across re-logins).
      for (final m in health.members) {
        if (m.sub == _authSub && m.role.isNotEmpty) {
          _userRole = m.role.toUpperCase();
          if (m.name.isNotEmpty) {
            _userName = m.name;
          }
          await _persistSession();
          break;
        }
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
          city: _userCity.isEmpty ? 'Unknown' : _userCity,
          wishlist: items,
          dob: _dob,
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
      await api.handleDropout(groupId: _groupId, authSub: _authSub);
      _groupId = '';
      _userRole = 'MEMBER';
      _groupHealth = null;
      _constraintValidation = null;
      _myMatch = null;
      _isMatchRevealed = false;
      _currentTabIndex = 0;
      await _persistSession();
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
    await prefs.remove(_kUserName);
    await prefs.remove(_kUserEmail);
    await prefs.remove(_kUserCity);
    await prefs.remove(_kUserRole);
    await prefs.remove(_kGroupId);
    await prefs.remove(_kIsKids);
    await prefs.remove(_kWishlist);
    await prefs.remove(_kDob);

    _authSub = '';
    _userName = '';
    _userEmail = '';
    _userCity = '';
    _userRole = 'MEMBER';
    _groupId = '';
    _isKidsAccount = false;
    _wishlist = const [];
    _dob = null;
    _groupHealth = null;
    _constraintValidation = null;
    _myMatch = null;
    _isMatchRevealed = false;
    _currentTabIndex = 0;
    _errorMessage = null;
    notifyListeners();
  }
}
