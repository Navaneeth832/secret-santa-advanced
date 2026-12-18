import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:secret_santa_plus/providers/session_provider.dart';
import 'package:secret_santa_plus/screens/login_screen.dart';
import 'package:secret_santa_plus/screens/main_shell_screen.dart';
import 'package:secret_santa_plus/services/api_service.dart';
import 'package:secret_santa_plus/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ApiService', () {
    test('sends exact JSON payloads for all 10 Lambda actions', () async {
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
                'name': 'Kunjava',
              }),
              200,
            );
          case 'add_constraint':
            return http.Response(jsonEncode({'status': 'RULE_ADDED'}), 200);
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
          city: 'Trivandrum',
          wishlist: ['Mug'],
          dob: '01/05/2014',
        ),
        'u2',
      );
      final kid = await api.kidsLogin(
        groupId: 'SANTA-9999',
        name: 'Kunjava',
        dob: '01/05/2014',
      );
      expect(kid.authenticated, true);
      expect(kid.authSub, 'kid_kunjava');

      await api.addConstraint(
        groupId: 'SANTA-9999',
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

      expect(captured.length, 10);
      expect(captured[1]['dob'], '01/05/2014');
      expect(captured[3]['mutual'], true);
    });

    test('handles 401 on kids_login and 404 on get_my_match cleanly', () async {
      final mockClient = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (body['action'] == 'kids_login') {
          return http.Response(
            jsonEncode({
              'authenticated': false,
              'error': 'Name or Date of Birth did not match.',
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

      expect(
        () => api.kidsLogin(groupId: 'G1', name: 'Kid', dob: '01/01/2015'),
        throwsA(isA<ApiException>()),
      );
      expect(await api.getMyMatch(groupId: 'G1', authSub: 'u1'), isNull);
    });
  });

  group('UI Role-Based Visibility & Flows', () {
    ApiService buildFakeApi({
      required String role,
      bool feasible = true,
      bool drawActive = false,
      bool reassigned = false,
    }) {
      return ApiService(
        client: MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          switch (body['action']) {
            case 'get_health':
              return http.Response(
                jsonEncode({
                  'group_name': 'Winter Gift Exchange 2026',
                  'budget_cap': '\$25',
                  'exchange_date': 'Dec 25, 2026',
                  'total_participants': 4,
                  'wishlists_ready': 4,
                  'exclusions_count': 1,
                  'gifts_purchased': 1,
                  'draw_active': drawActive,
                  'members': [
                    {'sub': 'u1', 'name': 'Alice', 'role': role},
                    {'sub': 'u2', 'name': 'Bob', 'role': 'MEMBER'},
                    {'sub': 'u3', 'name': 'Carol', 'role': 'MEMBER'},
                    {'sub': 'u4', 'name': 'Dave', 'role': 'MEMBER'},
                  ],
                  'exclusions': [
                    {'from': 'u1', 'to': 'u2'},
                  ],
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

    testWidgets('LoginScreen toggles between Email Login and Kids Login',
        (tester) async {
      tester.view.physicalSize = const Size(448, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final session = SessionProvider(apiService: buildFakeApi(role: 'MEMBER'));

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: session,
          child: MaterialApp(
            theme: AppTheme.buildTheme(),
            home: const LoginScreen(),
          ),
        ),
      );

      expect(find.text('Sign in with Email'), findsOneWidget);
      expect(find.text('Verify & Continue'), findsOneWidget);

      await tester.tap(find.text('Kids Login'));
      await tester.pumpAndSettle();

      expect(find.text('Kids Quick Sign-In'), findsOneWidget);
      expect(find.text('Group Code'), findsOneWidget);
      expect(find.text('Find My Profile'), findsOneWidget);
    });

    testWidgets('ADMIN sees Run Draw & Add Exclusion Rule; MEMBER does not',
        (tester) async {
      tester.view.physicalSize = const Size(448, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // 1. ADMIN session
      SharedPreferences.setMockInitialValues({
        'ss_auth_sub': 'u1',
        'ss_user_name': 'Alice',
        'ss_user_role': 'ADMIN',
        'ss_group_id': 'SANTA-2026',
      });
      final adminSession = SessionProvider(
        apiService: buildFakeApi(role: 'ADMIN', feasible: false),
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
      await tester.pumpAndSettle();

      expect(find.text('Conflict Found'), findsOneWidget);
      expect(find.text('Resolve Conflict to Run Draw'), findsOneWidget);

      await tester.tap(find.text('Rules'));
      await tester.pumpAndSettle();

      expect(find.text('Add Exclusion Rule'), findsOneWidget);
      expect(find.text('Impossible Draw Detected'), findsOneWidget);

      // 2. MEMBER session
      SharedPreferences.setMockInitialValues({
        'ss_auth_sub': 'u1',
        'ss_user_name': 'Alice',
        'ss_user_role': 'MEMBER',
        'ss_group_id': 'SANTA-2026',
      });
      final memberSession = SessionProvider(
        apiService: buildFakeApi(role: 'MEMBER', drawActive: true, reassigned: true),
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
