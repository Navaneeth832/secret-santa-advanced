import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:secret_santa_plus/main.dart';
import 'package:secret_santa_plus/models/models.dart';
import 'package:secret_santa_plus/providers/session_provider.dart';
import 'package:secret_santa_plus/screens/get_started_screen.dart';
import 'package:secret_santa_plus/screens/main_shell_screen.dart';
import 'package:secret_santa_plus/screens/tabs/rules_tab.dart';
import 'package:secret_santa_plus/services/api_service.dart';
import 'package:secret_santa_plus/services/cognito_auth_service.dart';
import 'package:secret_santa_plus/theme/app_theme.dart';

String _fakeJwt(String sub) {
  final header = base64Url.encode(utf8.encode('{"alg":"RS256"}'));
  final payload = base64Url.encode(utf8.encode('{"sub":"$sub"}'));
  return '$header.$payload.sig';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ApiService', () {
    test('sends exact JSON payloads for all Lambda actions', () async {
      final captured = <Map<String, dynamic>>[];

      final mockClient = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        captured.add(body);
        switch (body['action']) {
          case 'create_group':
            return http.Response(
              jsonEncode({'group_id': 'SANTA-9999', 'status': 'CREATED'}),
              200,
            );
          case 'join_group':
            return http.Response(
              jsonEncode({'status': 'JOINED', 'member_sub': body['auth_sub']}),
              200,
            );
          case 'kids_login':
            return http.Response(
              jsonEncode({
                'authenticated': true,
                'auth_sub': 'kid_kunjava',
                'group_id': 'SANTA-9999',
                'name': 'Kunjava',
                'role': 'MEMBER',
              }),
              200,
            );
          case 'get_user_groups':
            return http.Response(
              jsonEncode({
                'groups': [
                  {
                    'group_id': 'SANTA-9999',
                    'group_name': 'Padinjatte Exchange',
                    'budget_cap': '\$25',
                    'exchange_date': 'Dec 25, 2026',
                    'status': 'OPEN',
                    'admin_sub': 'u1',
                    'role': 'ADMIN',
                  },
                ],
              }),
              200,
            );
          case 'add_constraint':
            return http.Response(jsonEncode({'status': 'RULE_ADDED'}), 200);
          case 'remove_constraint':
            return http.Response(jsonEncode({'status': 'RULE_REMOVED'}), 200);
          case 'validate_constraints':
            return http.Response(
              jsonEncode({'feasible': false, 'conflict': 'Cycle broken'}),
              200,
            );
          case 'run_draw':
            return http.Response(
              jsonEncode({'status': 'DRAW_COMPLETE', 'assignments_created': 6}),
              200,
            );
          case 'handle_dropout':
            return http.Response(
              jsonEncode({'status': 'REPAIRED', 'affected_count': 1}),
              200,
            );
          case 'get_my_match':
            return http.Response(
              jsonEncode({
                'receiver_name': 'Girish',
                'receiver_city': 'Kochi',
                'wishlist': ['Travel Mug', 'Sci-Fi Book'],
                'purchased': false,
                'reassigned': true,
              }),
              200,
            );
          case 'mark_purchased':
            return http.Response(jsonEncode({'status': 'UPDATED'}), 200);
          case 'get_health':
            return http.Response(
              jsonEncode({
                'group_name': 'Winter Exchange',
                'budget_cap': '\$25',
                'exchange_date': 'Dec 25, 2026',
                'total_participants': 6,
                'wishlists_ready': 5,
                'exclusions_count': 1,
                'gifts_purchased': 2,
                'draw_active': true,
                'members': [
                  {'sub': 'u1', 'name': 'Alice', 'role': 'ADMIN'},
                  {'sub': 'u2', 'name': 'Bob', 'role': 'MEMBER'},
                ],
                'exclusions': [
                  {'from': 'u1', 'to': 'u2'},
                ],
              }),
              200,
            );
          default:
            return http.Response('Unknown action', 400);
        }
      });

      final api = ApiService(client: mockClient);

      expect(
        await api.createGroup(
          authSub: 'u1',
          adminName: 'Alice',
          groupName: 'Winter Exchange',
          budgetCap: '\$25',
          exchangeDate: 'Dec 25, 2026',
          city: 'Kochi',
        ),
        'SANTA-9999',
      );
      expect(
        await api.joinGroup(
          groupId: 'SANTA-9999',
          authSub: 'u2',
          name: 'Bob',
        ),
        'u2',
      );
      final kidNoGroup = await api.kidsLogin(
        name: 'Kunjava',
        passkey: '48291',
      );
      expect(kidNoGroup.authenticated, true);
      expect(kidNoGroup.authSub, 'kid_kunjava');
      expect(kidNoGroup.groupId, 'SANTA-9999');
      expect(kidNoGroup.role, 'MEMBER');

      final kidWithGroup = await api.kidsLogin(
        groupId: 'SANTA-9999',
        name: 'Kunjava',
        passkey: '48291',
      );
      expect(kidWithGroup.authenticated, true);

      final userGroups = await api.getUserGroups(authSub: 'u1');
      expect(userGroups.length, 1);
      expect(userGroups.first.groupName, 'Padinjatte Exchange');
      expect(userGroups.first.adminSub, 'u1');

      await api.addConstraint(
        groupId: 'SANTA-9999',
        giverSub: 'u1',
        receiverSub: 'u2',
        mutual: true,
      );
      await api.removeConstraint(
        groupId: 'SANTA-9999',
        authSub: 'u1',
        giverSub: 'u1',
        receiverSub: 'u2',
        mutual: true,
      );

      final val = await api.validateConstraints(groupId: 'SANTA-9999');
      expect(val.feasible, false);
      expect(val.conflict, 'Cycle broken');

      expect(await api.runDraw(groupId: 'SANTA-9999'), 6);
      expect(
        await api.handleDropout(groupId: 'SANTA-9999', authSub: 'u2'),
        1,
      );

      final match = await api.getMyMatch(
        groupId: 'SANTA-9999',
        authSub: 'u1',
      );
      expect(match, isNotNull);
      expect(match!.receiverName, 'Girish');
      expect(match.reassigned, true);

      await api.markPurchased(
        groupId: 'SANTA-9999',
        authSub: 'u1',
        purchased: true,
      );

      final health = await api.getHealth(groupId: 'SANTA-9999');
      expect(health.groupName, 'Winter Exchange');
      expect(health.members.length, 2);
      expect(health.exclusions.length, 1);

      expect(captured.length, 13);
      expect(captured[1].containsKey('dob'), isFalse);
      expect(captured[2].containsKey('group_id'), isFalse);
      expect(captured[2]['passkey'], '48291');
      expect(captured[3]['group_id'], 'SANTA-9999');
      expect(captured[4]['action'], 'get_user_groups');
      expect(captured[6]['action'], 'remove_constraint');
      expect(captured[6]['auth_sub'], 'u1');
      expect(captured[6]['mutual'], true);
    });

    test('handles 409 ambiguous kids_login, 401, and 404 on get_my_match',
        () async {
      final mockClient = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (body['action'] == 'kids_login') {
          if (body['name'] == 'Duplicate') {
            return http.Response(
              jsonEncode({
                'ambiguous': true,
                'error': 'Multiple kids matched. Enter Party Code.',
              }),
              409,
            );
          }
          return http.Response(
            jsonEncode({
              'authenticated': false,
              'error': 'Name or 5-digit passkey did not match.',
            }),
            401,
          );
        }
        return http.Response(
          jsonEncode({'error': 'No assignment found yet.'}),
          404,
        );
      });

      final api = ApiService(client: mockClient);

      await expectLater(
        () => api.kidsLogin(name: 'Duplicate', passkey: '48291'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 409)
              .having((e) => e.ambiguous, 'ambiguous', true),
        ),
      );
      await expectLater(
        () => api.kidsLogin(name: 'Kid', passkey: '48291'),
        throwsA(isA<ApiException>()),
      );
      expect(await api.getMyMatch(groupId: 'G1', authSub: 'u1'), isNull);
    });

    test('includes Authorization Bearer header when idToken is present',
        () async {
      String? authHeader;
      final mockClient = MockClient((request) async {
        authHeader = request.headers['Authorization'];
        return http.Response(
          jsonEncode({'feasible': true, 'conflict': null}),
          200,
        );
      });

      final api = ApiService(client: mockClient, idToken: 'jwt-token-123');
      await api.validateConstraints(groupId: 'SANTA-1');
      expect(authHeader, 'Bearer jwt-token-123');
    });
  });

  group('Models & Rule Deduplication', () {
    test('deduplicates mutual exclusions and resolves member names', () {
      final members = [
        const GroupMember(sub: 'sub-1', name: 'Priya', role: 'ADMIN'),
        const GroupMember(sub: 'sub-2', name: 'Girish', role: 'MEMBER'),
        const GroupMember(sub: 'sub-3', name: 'Chippu', role: 'MEMBER'),
      ];
      final exclusions = [
        const ExclusionEdge(from: 'sub-1', to: 'sub-2'),
        const ExclusionEdge(from: 'sub-2', to: 'sub-1'),
        const ExclusionEdge(from: 'sub-2', to: 'sub-3'),
      ];

      final rules = ExclusionRuleDisplay.buildList(
        members: members,
        exclusions: exclusions,
      );
      expect(rules.length, 2);
      expect(rules[0].mutual, isTrue);
      expect(rules[0].giverName, 'Priya');
      expect(rules[0].receiverName, 'Girish');
      expect(rules[1].mutual, isFalse);
      expect(rules[1].giverName, 'Girish');
      expect(rules[1].receiverName, 'Chippu');
    });
  });

  group('CognitoAuthService', () {
    test('handles returning user SIGN_IN flow with 8-digit EMAIL_OTP',
        () async {
      final targets = <String>[];
      final mockClient = MockClient((request) async {
        final target = request.headers['X-Amz-Target'] ?? '';
        targets.add(target);
        final body = jsonDecode(request.body) as Map<String, dynamic>;

        if (target.endsWith('.InitiateAuth')) {
          expect(body['AuthFlow'], 'USER_AUTH');
          expect(body['AuthParameters']['PREFERRED_CHALLENGE'], 'EMAIL_OTP');
          return http.Response(
            jsonEncode({
              'ChallengeName': 'EMAIL_OTP',
              'Session': 'sess_abc',
            }),
            200,
          );
        }
        if (target.endsWith('.RespondToAuthChallenge')) {
          expect(body['ChallengeName'], 'EMAIL_OTP');
          expect(body['Session'], 'sess_abc');
          expect(body['ChallengeResponses']['EMAIL_OTP_CODE'], '12345678');
          return http.Response(
            jsonEncode({
              'AuthenticationResult': {
                'IdToken': _fakeJwt('cognito-uuid-1111'),
              },
            }),
            200,
          );
        }
        return http.Response('{}', 400);
      });

      final cognito = CognitoAuthService(client: mockClient);
      final sendRes = await cognito.sendEmailOtp('Alice@Example.com');
      expect(sendRes.flow, CognitoAuthFlow.signIn);
      expect(sendRes.expectedDigits, 8);

      final authRes =
          await cognito.verifyEmailOtp('alice@example.com', '12345678');
      expect(authRes.authSub, 'cognito-uuid-1111');
      expect(authRes.email, 'alice@example.com');
      expect(targets.length, 2);
    });

    test(
        'handles first-time SIGN_UP flow on UserNotFoundException with 6-digit code',
        () async {
      final targets = <String>[];
      String? signupPassword;
      final mockClient = MockClient((request) async {
        final target = request.headers['X-Amz-Target'] ?? '';
        targets.add(target);
        final body = jsonDecode(request.body) as Map<String, dynamic>;

        if (target.endsWith('.InitiateAuth') &&
            body['AuthFlow'] == 'USER_AUTH') {
          return http.Response(
            jsonEncode({
              '__type': 'UserNotFoundException',
              'message': 'User does not exist.',
            }),
            400,
          );
        }
        if (target.endsWith('.SignUp')) {
          signupPassword = body['Password'] as String?;
          expect(signupPassword, isNotEmpty);
          return http.Response(
              jsonEncode({'UserSub': 'cognito-uuid-2222'}), 200);
        }
        if (target.endsWith('.ConfirmSignUp')) {
          expect(body['ConfirmationCode'], '654321');
          return http.Response('{}', 200);
        }
        if (target.endsWith('.InitiateAuth') &&
            body['AuthFlow'] == 'USER_PASSWORD_AUTH') {
          expect(body['AuthParameters']['PASSWORD'], signupPassword);
          return http.Response(
            jsonEncode({
              'AuthenticationResult': {
                'IdToken': _fakeJwt('cognito-uuid-2222'),
              },
            }),
            200,
          );
        }
        return http.Response('{}', 400);
      });

      final cognito = CognitoAuthService(client: mockClient);
      final sendRes = await cognito.sendEmailOtp('newuser@example.com');
      expect(sendRes.flow, CognitoAuthFlow.signUp);
      expect(sendRes.expectedDigits, 6);

      final authRes =
          await cognito.verifyEmailOtp('newuser@example.com', '654321');
      expect(authRes.authSub, 'cognito-uuid-2222');
      expect(targets.length, 4);
    });
  });

  group('UI Role-Based Visibility, Auto-Routing & Narrow Layout', () {
    ApiService buildFakeApi({
      required String role,
      String adminSub = 'u1',
      bool feasible = true,
      bool drawActive = false,
      bool reassigned = false,
      int memberCount = 4,
      List<Map<String, dynamic>>? userGroups,
      List<Map<String, dynamic>>? exclusionsOverride,
    }) {
      final members = List.generate(memberCount, (i) {
        const names = [
          'Alice',
          'Bob',
          'Carol',
          'Dave',
          'Priya',
          'Girish',
          'Chippu',
          'Appu',
          'Sheethu',
          'Bunny',
          'Kunjava',
          'Indu',
          'Sandeep',
          'Shobhana',
        ];
        final name = i < names.length ? names[i] : 'Member $i';
        return {
          'sub': 'u${i + 1}',
          'name': name,
          'role': i == 0 ? role : 'MEMBER',
        };
      });

      final exclusions = exclusionsOverride ??
          [
            {'from': 'u1', 'to': 'u2'},
            {'from': 'u2', 'to': 'u1'},
            {'from': 'u3', 'to': 'u4'},
          ];

      return ApiService(
        client: MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          switch (body['action']) {
            case 'get_user_groups':
              return http.Response(
                jsonEncode({'groups': userGroups ?? const []}),
                200,
              );
            case 'kids_login':
              if (body['name'] == 'AmbiguousKid' &&
                  body['group_id'] == null) {
                return http.Response(
                  jsonEncode({
                    'ambiguous': true,
                    'error': 'Multiple kids matched. Please enter Party Code.',
                  }),
                  409,
                );
              }
              return http.Response(
                jsonEncode({
                  'authenticated': true,
                  'auth_sub': 'kid_kunjava',
                  'group_id': body['group_id'] ?? 'SANTA-2026',
                  'name': body['name'],
                  'role': 'MEMBER',
                }),
                200,
              );
            case 'get_health':
              return http.Response(
                jsonEncode({
                  'group_name': 'Padinjatte Exchange',
                  'budget_cap': '\$25',
                  'exchange_date': 'Dec 25, 2026',
                  'admin_sub': adminSub,
                  'total_participants': memberCount,
                  'wishlists_ready': memberCount,
                  'exclusions_count': exclusions.length,
                  'gifts_purchased': 1,
                  'draw_active': drawActive,
                  'members': members,
                  'exclusions': exclusions,
                }),
                200,
              );
            case 'validate_constraints':
              return http.Response(
                jsonEncode({
                  'feasible': feasible,
                  'conflict': feasible ? null : 'Alice has no valid match.',
                }),
                200,
              );
            case 'remove_constraint':
              exclusions.removeWhere((e) =>
                  (e['from'] == body['giver_sub'] &&
                      e['to'] == body['receiver_sub']) ||
                  (body['mutual'] == true &&
                      e['from'] == body['receiver_sub'] &&
                      e['to'] == body['giver_sub']));
              return http.Response(jsonEncode({'status': 'RULE_REMOVED'}), 200);
            case 'get_my_match':
              if (!drawActive) {
                return http.Response(
                  jsonEncode({'error': 'No assignment found yet.'}),
                  404,
                );
              }
              return http.Response(
                jsonEncode({
                  'receiver_name': 'Girish',
                  'receiver_city': 'Kochi',
                  'wishlist': ['Insulated Travel Mug', 'Sci-Fi Paperback'],
                  'purchased': false,
                  'reassigned': reassigned,
                }),
                200,
              );
            case 'mark_purchased':
              return http.Response(jsonEncode({'status': 'UPDATED'}), 200);
            default:
              return http.Response(jsonEncode({'status': 'OK'}), 200);
          }
        }),
      );
    }

    testWidgets(
        'Auto-routes returning adult user with cached session & no groupId straight to Dashboard and retains admin via admin_sub',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({
        'ss_auth_sub': 'u1',
        'ss_user_name': 'Alice',
        'ss_is_kids': false,
      });

      final session = SessionProvider(
        apiService: buildFakeApi(
          role: 'MEMBER', // Even if member role says MEMBER, adminSub matches u1
          adminSub: 'u1',
          userGroups: [
            {
              'group_id': 'SANTA-PAD',
              'group_name': 'Padinjatte Exchange',
              'budget_cap': '\$25',
              'exchange_date': 'Dec 25, 2026',
              'status': 'OPEN',
              'admin_sub': 'u1',
              'role': 'MEMBER',
            },
          ],
        ),
      );

      await tester.pumpWidget(SecretSantaApp(sessionProvider: session));
      await tester.pumpAndSettle();

      expect(find.byType(MainShellScreen), findsOneWidget);
      expect(find.byType(GetStartedScreen), findsNothing);
      expect(find.text('Padinjatte Exchange'), findsOneWidget);
      expect(find.text('Run Secret Santa Draw'), findsOneWidget);
    });

    testWidgets(
        'Shows GetStartedScreen when get_user_groups returns empty list',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({
        'ss_auth_sub': 'u1',
        'ss_user_name': 'Alice',
        'ss_is_kids': false,
      });

      final session = SessionProvider(
        apiService: buildFakeApi(role: 'MEMBER', userGroups: const []),
      );

      await tester.pumpWidget(SecretSantaApp(sessionProvider: session));
      await tester.pumpAndSettle();

      expect(find.byType(GetStartedScreen), findsOneWidget);
      expect(find.text('Create a Party'), findsOneWidget);
      expect(find.text('Join a Party'), findsOneWidget);
    });

    testWidgets(
        'Kids Login omits Party Code by default, reveals inline on 409 ambiguous, and routes directly to Dashboard',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final session = SessionProvider(apiService: buildFakeApi(role: 'MEMBER'));

      await tester.pumpWidget(SecretSantaApp(sessionProvider: session));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kids Login'));
      await tester.pumpAndSettle();

      expect(find.text('Kids Quick Sign-In'), findsOneWidget);
      expect(find.text('Party Code'), findsNothing);
      expect(find.text('Exact Full Name'), findsOneWidget);
      expect(find.text('5-Digit Passkey'), findsOneWidget);

      // Trigger 409 ambiguous
      await tester.enterText(
          find.widgetWithText(TextField, 'e.g. Kunjava'), 'AmbiguousKid');
      await tester.enterText(
          find.widgetWithText(TextField, 'e.g. 48291'), '12345');
      await tester.ensureVisible(find.text('Find My Profile'));
      await tester.tap(find.text('Find My Profile'));
      await tester.pumpAndSettle();

      expect(find.text('Party Code'), findsOneWidget);

      // Resolve with Party Code and enter Dashboard directly
      await tester.enterText(
          find.widgetWithText(TextField, 'e.g. SANTA-26'), 'SANTA-2026');
      await tester.ensureVisible(find.text('Find My Profile'));
      await tester.tap(find.text('Find My Profile'));
      await tester.pumpAndSettle();

      expect(find.byType(MainShellScreen), findsOneWidget);
      expect(find.byType(GetStartedScreen), findsNothing);
    });

    testWidgets(
        'ADMIN sees dustbin delete button & deletes rule; MEMBER does not; 13+ members fit 360px cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // 1. ADMIN session with 14 members at 360px width
      SharedPreferences.setMockInitialValues({
        'ss_auth_sub': 'u1',
        'ss_user_name': 'Alice',
        'ss_user_role': 'ADMIN',
        'ss_group_id': 'SANTA-2026',
      });
      final adminSession = SessionProvider(
        apiService: buildFakeApi(
          role: 'ADMIN',
          feasible: false,
          memberCount: 14,
        ),
      );
      await adminSession.loadSession();

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: adminSession,
          child: MaterialApp(
            theme: AppTheme.buildTheme(),
            home: const MainShellScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Conflict Found'), findsOneWidget);
      expect(find.text('Resolve Conflict to Run Draw'), findsOneWidget);

      await tester.tap(find.text('Rules'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final rulesList = find.descendant(
        of: find.byType(RulesTab),
        matching: find.byType(Scrollable),
      ).first;

      await tester.scrollUntilVisible(
        find.text('Add Exclusion Rule'),
        200,
        scrollable: rulesList,
      );
      expect(find.text('Add Exclusion Rule'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Impossible Draw Detected'),
        200,
        scrollable: rulesList,
      );
      expect(find.text('Impossible Draw Detected'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Active Exclusion Rules'),
        200,
        scrollable: rulesList,
      );
      await tester.scrollUntilVisible(
        find.text('Carol  →  Dave'),
        200,
        scrollable: rulesList,
      );
      expect(find.text('Active Exclusion Rules'), findsOneWidget);
      expect(find.text('Alice  ⇄  Bob'), findsOneWidget);
      expect(find.text('Mutual'), findsOneWidget);
      expect(find.text('Carol  →  Dave'), findsOneWidget);
      expect(find.text('One-way'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsNWidgets(2));

      // Delete first rule via dustbin button
      await tester.ensureVisible(find.byIcon(Icons.delete_outline).first);
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Alice  ⇄  Bob'), findsNothing);
      expect(find.text('Carol  →  Dave'), findsOneWidget);

      // 2. MEMBER session
      SharedPreferences.setMockInitialValues({
        'ss_auth_sub': 'u1',
        'ss_user_name': 'Alice',
        'ss_user_role': 'MEMBER',
        'ss_group_id': 'SANTA-2026',
      });
      final memberSession = SessionProvider(
        apiService: buildFakeApi(
          role: 'MEMBER',
          adminSub: 'u2',
          drawActive: true,
          reassigned: true,
        ),
      );
      await memberSession.loadSession();

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: memberSession,
          child: MaterialApp(
            theme: AppTheme.buildTheme(),
            home: const MainShellScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Run Secret Santa Draw'), findsNothing);

      await tester.tap(find.text('Rules'));
      await tester.pumpAndSettle();
      expect(find.text('Add Exclusion Rule'), findsNothing);
      expect(find.text('View-only'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsNothing);

      // My Match unbox flow
      await tester.tap(find.text('My Match'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Tap to Unbox'), findsOneWidget);

      await tester.tap(find.text('Tap to Unbox'));
      await tester.pumpAndSettle();
      expect(find.text('Girish'), findsOneWidget);
      expect(find.text('Insulated Travel Mug'), findsOneWidget);
      expect(find.text('Mark Gift as Purchased'), findsOneWidget);

      // Profile reassigned banner
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Your assignment was updated due to a group change. Tap to view your new match.',
        ),
        findsOneWidget,
      );
    });
  });
}
