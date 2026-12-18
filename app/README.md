# Secret Santa+ ("Secret Santa, Sorted")

Production-ready Flutter application (Android, iOS, and Web) for **Secret Santa+**, built from the Stitch design system in `docs/stitch_secret_santa_mobile_app/` and wired to the live AWS Lambda backend.

## Project Structure

- `lib/models/` — Strongly typed models for group health, constraint validation, match details, and kids login.
- `lib/services/api_service.dart` — HTTP POST client covering all 10 AWS Lambda actions (`create_group`, `join_group`, `kids_login`, `add_constraint`, `validate_constraints`, `run_draw`, `handle_dropout`, `get_my_match`, `mark_purchased`, `get_health`).
- `lib/providers/session_provider.dart` — `ChangeNotifier` + `SharedPreferences` session state (`auth_sub`, `userName`, `userRole`, `groupId`, etc.) and backend orchestration.
- `lib/theme/app_theme.dart` — Color tokens (`#D32027`, `#FFFBF7`, `#F59E0B`, `#10B981`, `#EF4444`) and Google Fonts typography (`Dancing Script`, `Mulish`, `Instrument Sans`, `Spline Sans Mono`).
- `lib/widgets/` — Shared curved crimson `SantaHeader`, `ResponsiveFrame`, `FestiveCard`, `GiftBoxIllustration`, and interactive `CustomPainter` `ConstraintGraphWidget`.
- `lib/screens/` — `LoginScreen` (`Email Login` | `Kids Login`), `GetStartedScreen` + `CreatePartyDialog`, and `MainShellScreen` with 4 tabs (`Home`, `My Match`, `Rules`, `Profile`).

## Running & Verifying

```bash
cd app
flutter pub get
flutter analyze
flutter test
flutter build web
```
