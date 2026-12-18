# Secret Santa, Sorted (`Secret Santa+`)

> A privacy-first, serverless Secret Santa platform with a constraint-graph solver, minimal-perturbation dropout repair, and a zero-leak privacy model—built on AWS Free Tier.

![Flutter](https://img.shields.io/badge/Flutter-Web%20%26%20Android-02569B?logo=flutter&logoColor=white)
![Python](https://img.shields.io/badge/Python-AWS%20Lambda-3776AB?logo=python&logoColor=white)
![AWS Lambda](https://img.shields.io/badge/AWS-Lambda%20Function%20URL-FF9900?logo=awslambda&logoColor=white)
![Amazon DynamoDB](https://img.shields.io/badge/Amazon-DynamoDB-4053D6?logo=amazondynamodb&logoColor=white)
![Amazon Cognito](https://img.shields.io/badge/Amazon-Cognito%20Email%20OTP-DD344C?logo=amazonaws&logoColor=white)
![AWS Amplify](https://img.shields.io/badge/AWS-Amplify-FF9900?logo=awsamplify&logoColor=white)
![AWS Winter Hacks 2026](https://img.shields.io/badge/AWS%20Winter%20Hacks-2026-232F3E?logo=amazonaws&logoColor=white)

> **Live Demo URL (AWS Amplify):** `https://<your-amplify-url>`  
> **Demo Video (<3 min):** `https://youtu.be/<your-video-id>`

---

## The Problem & Why This Exists

Most Secret Santa apps are just a shuffled list—and real family or team exchanges break them fast:

- **Complex exclusion rules:** Couples, siblings, and households shouldn't draw each other (and sometimes rules are one-way, not just mutual).
- **Silent, undebuggable failures:** Naive random shuffling retries until it hangs or fails without explaining *which* rule made the draw impossible.
- **Disruptive late dropouts:** When one person backs out after gifts are already bought, basic tools force a full reshuffle—invalidating everyone's purchases.
- **Organizer snooping:** Most tools let the admin view every pairing in a table or export. A "secret" exchange isn't secret if one person holds the master sheet.

**Secret Santa, Sorted** treats matching as a graph constraint problem, repairs dropouts with minimal disruption, and enforces zero-leak privacy at the API/data layer.

---

## Core Engineering Highlights ("The Hard Parts")

### 1. Constrained Draw Solver (Randomized MRV Backtracking)
- Models participants and allowed pairings as a directed graph $G = (V, E)$.
- Enforces **no self-loops** and arbitrary **directed (`A → B`) or mutual (`A ⇄ B`) exclusion rules**.
- Uses **Minimum Remaining Values (MRV)** heuristic backtracking to assign the most constrained givers first, reducing dead-end search paths.
- Uses Python's `secrets.SystemRandom()` for cryptographically secure randomness rather than a predictable PRNG.
- Exposes pre-draw feasibility checks (`validate_constraints`) that return **plain-English conflict explanations** when a valid cycle does not exist—before the organizer ever hits Run Draw.

### 2. Minimal-Perturbation Dropout Repair (`handle_dropout`)
When participant `B` leaves an active exchange where $A \to B \to C$:
1. **Zero-impact splicing (preferred):** Re-links $A \to C$ directly, affecting only **1 giver** while leaving every other pairing untouched.
2. **1-swap repair (fallback):** If an exclusion blocks `A → C`, searches for a single valid swap that prioritizes givers who have **not** yet marked their gift as purchased.
3. Returns **only `{giver: new_target}`** for the 1–2 changed rows and increments the reassignment counter so unaffected participants never lose their existing match or gift progress.

### 3. Zero-Leak Privacy Model
- **No raw pairings endpoint:** Neither the UI nor the API ever exposes the full assignment map—not even to the group organizer (`admin_sub`).
- **Aggregate-only dashboard:** `get_health` returns summary metrics only (`total_participants`, `wishlists_ready`, `exclusions_count`, `gifts_purchased`, `reassignments_count`, `draw_active`), plus the member list and exclusion graph edges (never assignments).
- **Strict ownership checks:** `get_my_match` enforces `giver == auth_sub` and returns only the caller's assigned recipient, wishlist, `purchased` flag, and `reassigned` flag.
- **Role-enforced UI:** The interactive `ConstraintGraphWidget` (`app/lib/widgets/constraint_graph_widget.dart`) strictly visualizes exclusion rules, never pairings.

---

## System Architecture & AWS Services

```mermaid
flowchart LR
    subgraph Client["Client (Cross-Platform)"]
        Flutter["Flutter App\n(Web & Android)"]
    end

    subgraph AWS["AWS Cloud (eu-north-1 · Free Tier)"]
        Amplify["AWS Amplify\n(Web Hosting)"]
        Cognito["Amazon Cognito\n(Email OTP)"]
        Lambda["AWS Lambda (Python)\nLambda Function URL (CORS)"]
        DDB[("Amazon DynamoDB\nSecretSantaSorted")]
    end

    Amplify -. hosts .-> Flutter
    Flutter -- "Adults: Email OTP\n(USER_AUTH / SignUp)" --> Cognito
    Cognito -- "ID Token (JWT sub)" --> Flutter
    Flutter -- "Kids: Name + 5-Digit Passkey\n& POST JSON action" --> Lambda
    Lambda -- "TransactWriteItems /\nQuery / UpdateItem" --> DDB
```

- **Frontend Hosting:** Flutter Web deployed on **AWS Amplify**; Android APK built from the same codebase (`app/`).
- **Dual Auth:** **Amazon Cognito (Email OTP)** for adults (`app/lib/services/cognito_auth_service.dart`, issuing a JWT `sub`) plus passwordless **5-digit passkey** login for kids without email addresses.
- **Compute:** **AWS Lambda (Python)** exposed directly via a **Lambda Function URL** with CORS enabled—no API Gateway overhead.
- **Storage:** **Amazon DynamoDB** single-table design (`SecretSantaSorted`). Both `run_draw` and `handle_dropout` commit atomically using DynamoDB **`TransactWriteItems`**, preventing partial/corrupted pairing cycles.
- **Cost:** Runs at **`$0`** within AWS Free Tier / Always Free allowances.

### Single-Table DynamoDB Schema (`SecretSantaSorted`)

| Entity | `PK` | `SK` | Key Attributes |
| --- | --- | --- | --- |
| Group metadata | `GROUP#<id>` | `META` | `group_name`, `admin_sub`, `budget_cap`, `exchange_date`, `status` |
| Participant | `GROUP#<id>` | `MEMBER#<sub>` | `name`, `city`, `role`, `wishlist`, optional `passkey` |
| Exclusion rule | `GROUP#<id>` | `CONSTRAINT#<giver>#<receiver>` | Directed exclusion edge (mutual rules store both directions) |
| Draw assignment | `GROUP#<id>` | `ASSIGNMENT#<giver>` | `receiver_sub`, `purchased`, `reassigned` |

---

## Key Features & User Flows

- **Dual Login Modes** (`app/lib/screens/login_screen.dart`):
  - **Email Login:** Passwordless Amazon Cognito Email OTP (`InitiateAuth` with `USER_AUTH` + `EMAIL_OTP`, with automatic `SignUp` / `ResendConfirmationCode` fallback for new or unconfirmed emails).
  - **Kids Login:** Exact name + 5-digit passkey—no email required. Supports an optional **Party Code** field when multiple profiles share the same name/passkey (`409` / `ambiguous`).
- **Role-Based Experience** (`app/lib/screens/main_shell_screen.dart` with 4 tabs: `Home`, `My Match`, `Rules`, `Profile`):
  - **Admins:** Create parties (`CreatePartyDialog`), invite participants, add/remove directed or mutual exclusion rules, inspect the live **`Impossible Draw Detected`** conflict banner when rules are unsatisfiable, view aggregate health metrics (`Wishlists Ready`, `Gifts Purchased`, `Reassignments`), and trigger **`Run Secret Santa Draw`**.
  - **Participants:** Explore the interactive **View-only** constraint graph (pinch/drag/tap nodes to highlight exclusions), edit their private comma-separated wishlist, unbox their match with the animated **`Tap to Unbox`** card, toggle **`Mark Gift as Purchased`**, and opt out via **`Leave Exchange`** (triggering minimal-perturbation repair).

---

## API Reference (Lambda Function URL)

All requests are sent as `POST` JSON payloads with an `action` field (plus `Authorization: Bearer <idToken>` when signed in via Cognito) to the Lambda Function URL configured in [`app/lib/services/api_service.dart`](app/lib/services/api_service.dart).

> **Note:** The Python Lambda backend (`lambda_function.py`) is deployed on AWS Lambda (`eu-north-1`) and is not committed inside this repository. Below are the exact `action` routes wired by [`ApiService`](app/lib/services/api_service.dart).

| `action` | Role / Purpose | Key Request Fields | Key Response Fields |
| --- | --- | --- | --- |
| `create_group` | Create a new Secret Santa group | `auth_sub`, `admin_name`, `group_name`, `budget_cap`, `exchange_date`, `city` | `group_id` |
| `join_group` | Join a group or update wishlist/city (optional passkey for kids) | `group_id`, `auth_sub`, `name`, `city`, `wishlist`, optional `passkey` | `member_sub` |
| `kids_login` | Authenticate participant via name + 5-digit passkey | `name`, `passkey`, optional `group_id` | `authenticated`, `auth_sub`, `group_id`, `name`, `role` (`409` `ambiguous` on collision) |
| `get_user_groups` | List exchanges a user belongs to | `auth_sub` | `groups[]` |
| `add_constraint` | Admin: add one-way or mutual exclusion rule | `group_id`, `giver_sub`, `receiver_sub`, `mutual` | confirmation status |
| `remove_constraint` | Admin: remove one-way or mutual exclusion rule | `group_id`, `auth_sub`, `giver_sub`, `receiver_sub`, `mutual` | confirmation status |
| `validate_constraints` | Check graph feasibility before drawing | `group_id` | `feasible`, `conflict` |
| `run_draw` | Admin: run MRV backtracking solver and commit atomically | `group_id` | `assignments_created` |
| `handle_dropout` | Remove leaving member and run minimal-perturbation repair | `group_id`, `auth_sub` | `affected_count` (and changed pairs) |
| `get_my_match` | Fetch only caller's match (`giver == auth_sub`) | `group_id`, `auth_sub` | `receiver_name`, `receiver_city`, `wishlist`, `purchased`, `reassigned` (`404` before draw) |
| `mark_purchased` | Toggle caller's gift-purchased status | `group_id`, `auth_sub`, `purchased` | confirmation status |
| `get_health` | Aggregate group metrics & exclusion graph (zero pairings) | `group_id` | `total_participants`, `wishlists_ready`, `exclusions_count`, `gifts_purchased`, `reassignments_count`, `draw_active`, `members[]`, `exclusions[]` |

---

## Repository Structure

```text
secret_santa_adv/
├── app/
│   ├── android/                         # Android platform project
│   ├── assets/images/santa_avatar.png   # Header avatar asset
│   ├── ios/                             # iOS platform project
│   ├── lib/
│   │   ├── main.dart                    # App entry point
│   │   ├── models/models.dart           # Typed models & exclusion deduplication
│   │   ├── providers/session_provider.dart  # ChangeNotifier + SharedPreferences state
│   │   ├── screens/
│   │   │   ├── get_started_screen.dart  # Create / join party onboarding
│   │   │   ├── login_screen.dart        # Email OTP & Kids 5-digit passkey tabs
│   │   │   ├── main_shell_screen.dart   # 4-tab navigation shell
│   │   │   └── tabs/
│   │   │       ├── home_tab.dart        # Zero-leak dashboard & Run Draw control
│   │   │       ├── my_match_tab.dart    # Tap to Unbox, wishlist & purchase toggle
│   │   │       ├── rules_tab.dart       # Constraint graph, admin rules & conflict banner
│   │   │       └── profile_tab.dart     # Wishlist editor & Leave Exchange dropout flow
│   │   ├── services/
│   │   │   ├── api_service.dart         # POST JSON client for all 12 Lambda actions
│   │   │   └── cognito_auth_service.dart # Direct Cognito Email OTP REST client
│   │   ├── theme/app_theme.dart         # Colors & Google Fonts typography
│   │   └── widgets/
│   │       ├── constraint_graph_widget.dart # Interactive CustomPainter exclusion graph
│   │       ├── gift_box_illustration.dart   # Unbox gift animation widget
│   │       ├── responsive_frame.dart        # Responsive layout & FestiveCard
│   │       └── santa_header.dart            # Curved header with Zero-Leak Mode badge
│   ├── test/app_test.dart               # Unit & widget tests (mocked HTTP/Cognito)
│   ├── web/                             # Flutter Web assets & manifest
│   ├── pubspec.yaml
│   └── README.md
├── docs/stitch_secret_santa_mobile_app/ # HTML design references (9 screens)
├── seed_demo.py                         # Seeds 12 demo participants & 5-digit passkeys
├── passkeys_ctt1.json                   # Generated passkeys output from seed_demo.py
└── README.md
```

---

## Local Setup & Running

### Prerequisites
- Flutter SDK (Dart SDK `^3.14.3` per [`app/pubspec.yaml`](app/pubspec.yaml))
- Python 3 (only for [`seed_demo.py`](seed_demo.py))

### Run the Flutter App Locally (Web)
```bash
cd app
flutter pub get
flutter run -d chrome
```

### Analyze & Test
```bash
cd app
flutter analyze
flutter test
```

### Production Builds
```bash
# Web bundle (for AWS Amplify hosting)
cd app
flutter build web --release

# Android APK
flutter build apk --release
```

### Seed a Demo Group
Update `URL` and `GROUP_ID` inside [`seed_demo.py`](seed_demo.py) if targeting your own group, then run from the repository root:

```bash
python3 seed_demo.py
```

This joins 12 demo participants via `join_group` with cryptographically generated 5-digit passkeys (`random.SystemRandom()`) and writes the resulting map to `passkeys_ctt1.json`.

---

## What I Learned

- **Single-table DynamoDB modeling:** Packing metadata, members, directed constraints, and assignments under a single `GROUP#<id>` partition key with prefixed sort keys keeps reads fast and eliminates cross-table joins.
- **Atomic state transitions with `TransactWriteItems`:** Writing the full draw result or a dropout repair inside a single transaction guarantees no participant ever ends up dangling or matched twice if a request fails mid-flight.
- **Privacy enforced at the data/API layer, not the UI:** Hiding buttons in Flutter isn't real privacy—returning aggregate counts from `get_health` and scoping `get_my_match` to `giver == auth_sub` makes pairings genuinely uninspectable even by the organizer.
- **Integrating Cognito Email OTP with Flutter Web:** Calling Cognito's `USER_AUTH` (`EMAIL_OTP`) JSON API directly from Dart avoided heavy SDK bloat, while cleanly handling `UserNotFoundException` (`SignUp`) and `UserNotConfirmedException` (`ResendConfirmationCode`) for a single frictionless login box.
