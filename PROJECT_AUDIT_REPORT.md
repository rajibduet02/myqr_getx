# AttoQR (`myqr_getx`) — Project Audit Report

| Item | Value |
|---|---|
| Audit date | 2026-12-03 |
| Audit type | Read-only static analysis, plus one isolated runtime probe of the CRC routine (see §16, C-1) |
| Repository state | Branch `main`, HEAD `a146d7e`, with a large set of **uncommitted** working-tree changes (see §20) |
| Scope | `lib/` (101 Dart files, ~12,200 lines), `test/` (11 files), `pubspec.yaml`, Android/iOS/web/desktop platform folders, configuration files |
| Files modified by audit | None. This report is the only new file |

**Legend used throughout this report**

- **[Verified]**: confirmed directly in source code, with file and line references.
- **[Runtime-verified]**: confirmed by actually executing code during this audit.
- **[Assumption]**: inferred from evidence, but not provable from code alone.
- **[Recommendation]**: proposal for future work. Nothing was implemented.

---

## 1. Executive Summary

AttoQR is a Flutter mobile application for **scanning, decoding, validating, and generating EMVCo merchant-presented payment QR codes**. It is tailored for the **Bangladesh payment ecosystem (NPSB / Bangladesh Bank)**. It also generates generic QR codes (URL, phone, SMS, e-mail, plain text, and so on). A distinctive feature is the **Client QR**: the payload is signed with an **Ed25519 digital signature**, generated from keys that the app creates and keeps in platform secure storage.

Key facts:

- **Architecture:** feature-first folders using **GetX** (bindings, `GetxController` controllers, `GetView` views) with a thin `shared/` layer. It is not Clean Architecture. There is one "repository" (`EmvcoRepository`), which is actually an in-memory parser over a hardcoded specification catalogue.
- **Persistence today:** the only persistent business data is **Ed25519 key pairs in `flutter_secure_storage`**. Everything else is in memory: scan results, form inputs, generated QR payloads, and settings toggles. All of it is lost when the screen is closed or the app restarts. **No SQLite, Hive, SharedPreferences, or file database exists.**
- **Server dependencies:** there is **no application backend**. Internet is used only by Firebase Cloud Messaging (push notifications), Google AdMob with UMP consent (ads), and the external privacy-policy link. The core QR features are computationally offline.
- **SQLite readiness:** feasible and low-risk, because there is no existing data to migrate (apart from key metadata). However, there is **no repository or service abstraction** for the data the app would store. A data layer must be introduced, not swapped in.
- **Critical defect found:** the EMVCo CRC-16 implementation produces **wrong check values for about 5.5% of ASCII payloads** and for **any payload containing non-ASCII characters**. **[Runtime-verified]** This affects both generated QR codes and the validation of scanned QR codes. Fix it before, or together with, any SQLite work, so that wrong payloads are not persisted.
- **Platform reality:** although every Flutter platform folder exists, the app is only practically runnable on **Android**. iOS lacks the required Firebase config and the camera, photo, and AdMob `Info.plist` entries. Web and desktop fail at the unconditional `Firebase.initializeApp()`. **[Verified statically; not run]**

---

## 2. Application Purpose

### 2.1 Identity

| Attribute | Value | Evidence |
|---|---|---|
| Display name | **AttoQR** | `lib/main.dart:39`, `android/app/src/main/AndroidManifest.xml:7`, `ios/Runner/Info.plist:8` |
| Package name | `myqr_getx` | `pubspec.yaml:1` |
| Description | "QR Generator-Scanner with EMVCO support (GetX architecture)." | `pubspec.yaml:2` |
| Version | `1.0.0+4` | `pubspec.yaml:4` |
| Android applicationId | `com.dev.myqr` | `android/app/build.gradle.kts:34` |
| Publisher (brand) | attoEXA Solutions | `lib/core/theme/app_colors.dart:3`, privacy URL in `lib/core/constants/privacy_policy_config.dart:4` |

### 2.2 Purpose, objectives, users, and problems solved

| Topic | Finding | Basis |
|---|---|---|
| Purpose | Developer and operations tool for creating, inspecting, and validating EMVCo payment QR payloads, plus a general QR utility | [Verified] Features in `lib/features/*` |
| Business objectives | (1) Produce spec-compliant EMVCo merchant QR codes. (2) Produce signed "Client QR" codes for interbank transfers in Bangladesh (MCC `4829` = money transfer, GUID `bd.org.bb.npsb`). (3) Explain the EMVCo fields (Knowledge Base). (4) Monetise through AdMob banners | [Verified] `client_qr_controller.dart:79`, `client_qr_tag26_payment_network_state.dart:4`, `ad_service.dart` |
| Target users | [Assumption] Payment engineers, bank and MFS QA testers, merchant-onboarding staff, and technically literate merchants in Bangladesh. Evidence: the institution list (BRAC, Dhaka, Eastern, Prime, and Meghna Banks), raw TLV editing, key generation, the debug "Disable Validation" option, and the CRC tool | `lib/shared/models/recipient_institution_ids.dart:24-30` |
| Problems solved | Decoding opaque EMVCo strings into labelled fields; checking CRC and signatures; building TLV payloads without manual length/CRC arithmetic; signing recipient data | [Verified] |

### 2.3 Primary business functionalities

1. Scan a QR from the camera or gallery; detect EMVCo; decode TLV into named fields; drill into nested templates (26–51, 62, 64, 80–99); search fields; toggle the raw view; open URL/tel/sms/mailto/geo content.
2. Validate EMVCo: CRC-16/CCITT-FALSE, the Ed25519 signature in tags 80/81, and mandatory payment fields.
3. Generate a Merchant QR (EMVCo root tags 00–99, with sub-forms for tags 26, 62 (including merchant channel 62-11), and 64).
4. Generate a Client QR (fixed MCC, required Ed25519 signature split across tags 80/81).
5. Manage keys: generate and store Ed25519 private and public keys per recipient institution.
6. Generate CRC: append the CRC to a pasted payload ending in `6304`.
7. Generate other QR types (12 menu types; only phone, SMS, and e-mail get special formatting).
8. Render the QR image (error-correction level H, with an embedded logo) and share it as a PNG.
9. EMVCo Knowledge Base: a searchable reference of root-tag definitions.
10. Ads with Google UMP consent; privacy dialog.
11. Firebase push notifications, with a deep link to "Other QR".

### 2.4 Supported platforms and SDK

| Item | Value | Evidence / note |
|---|---|---|
| Dart SDK constraint | `^3.10.7` | `pubspec.yaml:7` |
| Flutter channel/revision | stable, `bd7a4a6b5576630823ca344e3e684c53aa1a0f46` | `.metadata` |
| Android | **Supported and configured** (Firebase `google-services.json`, AdMob App ID, permissions, release signing, ProGuard, Java 17, desugaring) | `android/app/build.gradle.kts`, `AndroidManifest.xml` |
| iOS | Folder present, **not production-configured**: no `GoogleService-Info.plist`, no `NSCameraUsageDescription` / `NSPhotoLibraryUsageDescription`, no `GADApplicationIdentifier`. The iOS banner uses a Google **test** unit | `ios/Runner/Info.plist`, `ad_service.dart:33-34,54-56` |
| Web / Windows / Linux / macOS | Scaffold folders only. `main()` awaits `Firebase.initializeApp()` without options (`main.dart:16`), which fails without platform config. **[Assumption: startup failure; not run]** | `lib/main.dart:14-30` |

### 2.5 Entry point

`lib/main.dart` → `main()` (lines 14–30):

1. `WidgetsFlutterBinding.ensureInitialized()`
2. `await Firebase.initializeApp()`, then register `firebaseBackgroundHandler`
3. `await NotificationService().init()` (local notifications)
4. `ConsentService.initialize()` (Google UMP, 10 s / 45 s timeouts); `Get.put` as permanent
5. `AdService` `Get.put` as permanent; `enableAds()` if consent allows
6. `runApp(MyQrGetxApp)`, a `GetMaterialApp` with `initialBinding: InitialBinding` (registers `FirebaseService` via `putAsync`), `initialRoute: '/'`

### 2.6 Implementation status

| Functionality | Status | Notes |
|---|---|---|
| Scan (camera/gallery), decode, drill-down, search, raw view | **Complete** | Business correctness is affected by the CRC defect (§16 C-1) |
| EMVCo validation (CRC, signature, payment fields) | **Complete, with defects** | CRC defect; signatures only verifiable on the device that generated the keys |
| Merchant QR generation | **Complete, with defects** | CRC defect; tag 99 is unreachable in the dropdown |
| Client QR generation and signing | **Complete, with design gaps** | Signature covers only name and PAN |
| Key generation and storage | **Partial** | Create and read only. No list, delete, rotate, export, or import |
| CRC tool | **Complete** | Inherits the CRC defect |
| Other QR | **Partial** | 9 of 12 types emit raw text with no format (Wi-Fi, vCard, BizCard, calendar, FaceTime, geo, URL, plain text, e-mail address is formatted). No input validation |
| QR image and share | **Complete** | |
| Knowledge Base | **Complete** (root tags only) | Sub-template specs are not browsable |
| Ads and consent | **Complete** (Android) | |
| Push notifications | **Complete** (receive and display only) | No token registration (by design, `firebase_service.dart:105-110`) |
| History, favourites, saved templates, persistence | **Missing** | No persistence layer exists |
| Settings persistence ("Show Validation" toggle) | **Missing** | Reset each launch |
| Authentication / user accounts | **Not present** (not in scope of the current design) | |

---

## 3. Technology Stack

| Layer | Technology |
|---|---|
| UI framework | Flutter (Material 3 theming with custom "glass" components) |
| Language | Dart 3.10+ (records and `switch` expressions are used) |
| State management, DI, routing | GetX `get: ^4.7.2` |
| Camera / barcode | `mobile_scanner ^7.0.1`, `image_picker ^1.1.2` |
| QR rendering | `qr_flutter ^4.1.0`, `screenshot ^3.0.0` |
| Sharing / files | `share_plus ^11.0.0`, `path_provider ^2.1.5` |
| Cryptography | `cryptography ^2.7.0` (Ed25519), custom PKCS#8/SPKI PEM encoders |
| Secure storage | `flutter_secure_storage ^10.3.1` |
| Messaging | `firebase_core ^3.13.0`, `firebase_messaging ^15.2.5`, `flutter_local_notifications ^19.0.0` |
| Ads / consent | `google_mobile_ads ^6.0.0` (includes the UMP SDK) |
| Misc UI | `fluttertoast ^8.2.12`, `font_awesome_flutter ^11.0.0`, `url_launcher ^6.3.1`, `cupertino_icons ^1.0.8` |
| Testing | `flutter_test`, `flutter_lints ^6.0.0` |
| Android build | AGP with Kotlin DSL, Java 17, core-library desugaring, ProGuard, Google Services plugin |

---

## 4. Complete Relevant File and Folder Structure

Generated, cache, and build folders are excluded: `.dart_tool/`, `build/`, `android/build/`, `*/ephemeral/`, `GeneratedPluginRegistrant*`, `generated_plugin*`.

```text
myqr_getx/
├── pubspec.yaml                 # deps, assets, font
├── pubspec.lock
├── analysis_options.yaml        # flutter_lints only, no custom rules
├── .gitignore                   # ignores key.properties, *.jks, *.keystore, build, .dart_tool
├── .metadata                    # Flutter stable revision
├── README.md                    # default Flutter template text (no project docs)
├── logo.png                     # root copy of logo (not referenced by code)
├── assets/
│   ├── font/cambria.ttf         # app font family "cambria"
│   └── images/
│       ├── logo.png             # USED – embedded in generated QR (qr_image_view.dart:75)
│       ├── qr.png               # declared, UNUSED
│       ├── qrembed.png          # declared, UNUSED
│       ├── asthalogo.jpeg       # declared, UNUSED
│       └── asthalogo1.jpeg      # not declared, UNUSED
├── lib/
│   ├── main.dart                # bootstrap + GetMaterialApp + global theme
│   ├── core/
│   │   ├── constants/
│   │   │   ├── app_constants.dart          # global mutable `disableValidation`
│   │   │   └── privacy_policy_config.dart  # privacy URL + safe Uri parsing
│   │   ├── routes/
│   │   │   ├── app_routes.dart             # 5 route names
│   │   │   └── app_pages.dart              # GetPage list + bindings
│   │   ├── services/
│   │   │   ├── ad_service.dart             # AdMob banner lifecycle, placements, unit IDs
│   │   │   ├── consent_service.dart        # Google UMP consent
│   │   │   ├── firebase_service.dart       # FCM setup + NotificationNavigation
│   │   │   └── notification_service.dart   # local notifications + background handler
│   │   └── theme/  app_colors.dart, app_styles.dart, glass_theme.dart
│   ├── features/
│   │   ├── home/            binding/home_binding.dart (HomeBinding + InitialBinding)
│   │   │                    controller/home_controller.dart
│   │   │                    view/home_view.dart, view/privacy_menu_button.dart
│   │   ├── scan/            binding/, controller/scan_controller.dart (+ private _BarcodeScanPage)
│   │   │                    view/scan_view.dart
│   │   │                    widgets/emvco_validation_glass_panel.dart, scan_glass_options_menu.dart
│   │   ├── generate/        binding/, controller/ (empty shell), view/generate_view.dart
│   │   ├── emvco_generator/ binding/emvco_generator_binding.dart, generate_crc_binding.dart
│   │   │                    controller/emvco_generator_controller.dart, generate_crc_controller.dart
│   │   │                    services/emvco_private_key_storage_service.dart  (KEY PERSISTENCE)
│   │   │                    services/emvco_key_generation_service.dart       (UNUSED)
│   │   │                    utils/ed25519_pkcs8_pem.dart, ed25519_spki_pem.dart
│   │   │                    view/emvco_generator_view.dart, generate_crc_view.dart,
│   │   │                         generate_keys_bottom_sheet.dart
│   │   ├── merchant_qr/     controller/merchant_qr_controller.dart
│   │   │                    models/ (channel options/state, tag26 state, institution typedefs)
│   │   │                    view/merchant_qr_view.dart + 4 bottom sheets (26, 62, 62-11 channel, 64)
│   │   │                    widgets/ form tiles, institution pickers, sheet theme
│   │   ├── client_qr/       config/client_qr_signature_config.dart (UNUSED)
│   │   │                    controller/client_qr_controller.dart
│   │   │                    models/ (tag26, tag27, tag80/81 states, institution typedefs)
│   │   │                    services/client_qr_signature_service.dart
│   │   │                    view/client_qr_view.dart + dialogs/sheets (26, 27, 62, 64, 80/81,
│   │   │                         keys-required, signature dialog (UNUSED))
│   │   │                    widgets/ form tiles, institution pickers, sheet theme
│   │   ├── other_qr/        binding/, controller/other_qr_controller.dart, view/other_qr_view.dart
│   │   ├── qr_image/        binding/, controller/qr_image_controller.dart, view/qr_image_view.dart
│   │   └── knowledge_base/  controller/knowledge_base_controller.dart, view/knowledge_base_view.dart
│   └── shared/
│       ├── crc/             crc.dart, crcParameters.dart, crc_Helper.dart, crc_std_parameters.dart
│       ├── emvco/           emvco_crc.dart, emvco_crc_generator.dart, emvco_payment_fields.dart,
│       │                    emvco_qr_validation_result.dart, emvco_qr_validation_service.dart,
│       │                    emvco_tlv_parser.dart
│       ├── models/          emv_spec.dart, emv_field.dart, emvco_spec_list.dart (677 lines, catalogue),
│       │                    recipient_institution_ids.dart, recipient_institution_types.dart
│       ├── repositories/    emvco_repository.dart
│       └── widgets/         ad_banner_widget.dart, app_dropdown.dart, card_component.dart,
│                            glass_app_bar.dart, glass_background.dart, glass_container.dart,
│                            glass_fab.dart, glass_scaffold.dart, glossy_button.dart (UNUSED)
├── test/                    11 test files (see §18)
├── android/
│   ├── app/build.gradle.kts           # signing from key.properties, ProGuard, google-services
│   ├── app/google-services.json       # Firebase Android config (tracked in git)
│   ├── app/proguard-rules.pro         # (untracked)
│   ├── app/src/main/AndroidManifest.xml
│   ├── app/src/main/res/xml/backup_rules.xml, data_extraction_rules.xml
│   ├── app/src/main/kotlin/com/dev/myqr/myqr_getx/MainActivity.kt   # default FlutterActivity
│   ├── key.properties                 # present locally, git-ignored
│   └── upload-keystore.jks            # present locally, git-ignored
├── ios/Runner/  AppDelegate.swift, Info.plist (no camera/photo/AdMob keys)
├── web/ windows/ linux/ macos/        # default Flutter scaffolds, no customisation
└── integration_test/                  # DOES NOT EXIST
```

### 4.1 Responsibilities of important source files

| File | Layer | Responsibility | Depends on | Used by |
|---|---|---|---|---|
| `lib/main.dart` | Bootstrap / config | Init Firebase, notifications, consent, ads; theme; routes | core services, `app_pages` | — |
| `core/routes/app_pages.dart` | Navigation | Maps 5 routes to views and bindings | feature views/bindings | `main.dart` |
| `core/services/ad_service.dart` | Service (infra) | Lazily loads/disposes one `BannerAd` per `AdPlacement`; consent epoch guards | `google_mobile_ads` | `AdBannerWidget`, every controller holds a reference |
| `core/services/consent_service.dart` | Service (infra) | UMP consent info, form, and privacy options | `google_mobile_ads`, `AdService` | `main.dart`, `PrivacyMenuButton` |
| `core/services/firebase_service.dart` | Service (infra) | FCM permission, foreground/opened handlers, payload routing (`GOQR` → `/OtherQR`) | `firebase_messaging`, `NotificationService` | `InitialBinding`, `HomeController` |
| `core/services/notification_service.dart` | Service (infra) | Local notification channel and display; background handler | `flutter_local_notifications` | `main.dart`, `FirebaseService` |
| `core/constants/app_constants.dart` | Config | Global mutable `disableValidation` flag | — | merchant/client views, merchant controller, generator controller |
| `features/scan/controller/scan_controller.dart` | Business logic + UI glue | Camera/gallery decode, TLV extraction, validation, search, content-type detection, URL launch | `EmvcoRepository`, `EmvcoQrValidationService`, `mobile_scanner`, `image_picker`, `url_launcher` | `ScanView`, `ScanGlassOptionsMenu` |
| `features/merchant_qr/controller/merchant_qr_controller.dart` | Business logic + form state | 100 `TextEditingController`s (tags 00–99), sub-template builders, TLV assembly, CRC, validation | `EmvcoRepository`, `CRC`, `EmvcoPaymentFields` | `MerchantQrView`, merchant sheets |
| `features/client_qr/controller/client_qr_controller.dart` | Business logic + form state | Same as merchant, plus tag 27 and tags 80/81 signature templates, signing flow | `ClientQrSignatureService`, `EmvcoPrivateKeyStorageService` | `ClientQrView`, client dialogs |
| `features/client_qr/services/client_qr_signature_service.dart` | Domain service | Build signing payload (name+PAN, whitespace stripped), sign with Ed25519, split into 2×44 chars | `cryptography` | client controller, validation service |
| `features/emvco_generator/services/emvco_private_key_storage_service.dart` | **Data access** | Generate, store, and read Ed25519 keys in secure storage, keyed by institution | `flutter_secure_storage`, `cryptography`, PEM utils | keys sheet, client controller, validation service |
| `features/emvco_generator/utils/ed25519_*_pem.dart` | Utility | DER/PEM encode/decode (PKCS#8 private, SPKI public) | — | key storage, validation |
| `features/emvco_generator/controller/generate_crc_controller.dart` | Business logic | Paste/clear/generate CRC → navigate to image | `EmvcoCrcGenerator` | `GenerateCrcView` |
| `features/other_qr/controller/other_qr_controller.dart` | Business logic | Type list, content formatting (`tel:`, `sms:`, `mailto:`) | — | `OtherQrView` |
| `features/qr_image/controller/qr_image_controller.dart` | Business logic + file I/O | Reads route argument; screenshot → temp PNG → share → delete | `screenshot`, `share_plus`, `path_provider` | `QrImageScreen` |
| `features/knowledge_base/controller/knowledge_base_controller.dart` | Business logic | Loads the root spec list; search | `EmvcoRepository` | `KnowledgeBaseView` |
| `shared/repositories/emvco_repository.dart` | "Repository" (in-memory) | Wraps `EMVCOSpecList`; TLV → `List<emvFileds>` | models | scan, merchant, client, KB controllers |
| `shared/models/emvco_spec_list.dart` | Static data | Hardcoded EMVCo catalogue: root 0–99, tag 62 subtags, tag 64 subtags, 26–51 template, 80–99 template | `EMVSpec` | repository |
| `shared/emvco/emvco_tlv_parser.dart` | Domain utility | Strict TLV parse to `Map<String,String>`; CRC split | — | validation, CRC generator |
| `shared/emvco/emvco_crc.dart` | Domain utility | CRC-16/CCITT-FALSE → 4 hex chars (**defective**, §16 C-1) | `shared/crc/*` | validation, CRC generator, tests |
| `shared/emvco/emvco_payment_fields.dart` | Business rules | Mandatory-field rules (00, 02–51, 52, 53, 58, 59, 60, 01/54/55/56/57) | — | validation service, merchant controller |
| `shared/emvco/emvco_qr_validation_service.dart` | Domain service | Full validation pipeline (CRC → signature → payment fields) | parser, CRC, key storage, signature service | `ScanController` |
| `shared/crc/*` | Utility (ported from C#) | Generic table-driven BigInt CRC engine | `cryptography` (only for the `HashSink` type) | merchant/client controllers, `EmvcoCrc` |
| `shared/widgets/*` | UI | Glass design system, ad banner, dropdown | theme, `AdService` | all views |

---

## 5. Architecture Analysis

### 5.1 Pattern identification

**Custom feature-first GetX MVC/MVVM hybrid.** [Verified]

- **Feature-first folders** (`features/<feature>/{binding,controller,view,widgets,models,services}`).
- **GetX "MVC"**: `GetxController` holds both UI objects (`TextEditingController`, `GlobalKey<FormState>`, even `Widget` lists) and business logic. Views are `GetView<T>` or `StatelessWidget` with `Obx`.
- A **shared kernel** (`lib/shared/`) contains EMVCo domain logic, models, a repository, and UI widgets.
- **Not Clean Architecture:** there are no domain/use-case layers, no repository interfaces, and no data-source separation. Controllers instantiate dependencies directly (for example `final EmvcoRepository _repository = EmvcoRepository();` in `scan_controller.dart:18`, `merchant_qr_controller.dart:22`, `client_qr_controller.dart:25`, `knowledge_base_controller.dart:10`).

### 5.2 Layer assessment

| Layer | Exists? | Where | Observations |
|---|---|---|---|
| Presentation | Yes | `features/*/view`, `features/*/widgets`, `shared/widgets` | Large files (sheet themes 404–495 lines, keys sheet 704 lines). Merchant and client widgets are near-duplicates |
| Business logic | Mixed | Controllers + `shared/emvco/*` + `client_qr_signature_service.dart` | The EMVCo validation/CRC/TLV logic is cleanly separated and tested. Form assembly logic is in controllers and duplicated |
| Data layer | Minimal | `emvco_private_key_storage_service.dart` (secure storage), `emvco_spec_list.dart` (static), temp PNG in `qr_image_controller.dart` | No abstraction or interface |
| Repository layer | Nominal | `shared/repositories/emvco_repository.dart` | In-memory spec lookup plus parser; not a persistence repository |
| Service layer | Yes (infra) | `core/services/*` | Ads, consent, FCM, notifications; constructor injection exists in `AdService` (testable) |
| Dependency injection | GetX service locator | `Get.put`, `Get.lazyPut`, `Get.putAsync`, `Get.find` | Inconsistent: some routes use bindings, while `EmvcoGeneratorView`, `MerchantQrView`, `ClientQrView`, `OtherQrView`, and `KnowledgeBaseView` call `Get.put(...)` inside `build()` |
| State management | GetX reactive (`.obs`, `Rxn`, `RxList`, `Obx`) + local `StatefulWidget`/`setState` + `TextEditingController` | Controllers, sheets | `RxList<Widget>` stores widget instances in controllers (`merchant_qr_controller.dart:55-56`, `client_qr_controller.dart:63-64`) |
| Navigation | GetX named routes + `Get.to` + modal sheets/dialogs | `core/routes/*` | Data passed through `Get.arguments` (QR string) |
| Error handling | Toasts plus `catch (_)` swallowing | Throughout | No logging/crash reporting, no typed error model except validation reasons and key exceptions |
| Lifecycle | `GetxController.onInit/onClose` dispose controllers; GetX SmartManagement disposes route-scoped controllers | | Form state is lost when the EMVCo Generator route is popped |
| Separation of concerns | Partial | | Domain utilities are good. Controllers mix UI widgets and logic |

### 5.3 Dependency injection registry

| Dependency | Registration | Scope | Location |
|---|---|---|---|
| `ConsentService` | `Get.put(permanent)` | App | `main.dart:22` |
| `AdService` | `Get.put(permanent)` (also fallback in `InitialBinding`) | App | `main.dart:24`, `home_binding.dart:22-30` |
| `FirebaseService` | `Get.putAsync` | App | `home_binding.dart:31-33` |
| `NotificationService` | Not registered; instantiated in `main` and used statically | App | `main.dart:18` |
| `HomeController`, `ScanController` | `lazyPut` via `HomeBinding` | `/` route | `home_binding.dart:13-16` |
| `GenerateController` | `lazyPut` inside `GenerateView.build` | `/` route | `generate_view.dart:16-18` |
| `KnowledgeBaseController` | `Get.put` in `build` | `/` route | `knowledge_base_view.dart:16` |
| `EmvcoGeneratorController` | Binding `lazyPut` **and** `Get.put` in build | `/GenerateEMVCO` | `emvco_generator_binding.dart`, `emvco_generator_view.dart:19` |
| `MerchantQrController`, `ClientQrController` | `Get.put` in tab `build` | `/GenerateEMVCO` | `merchant_qr_view.dart:22`, `client_qr_view.dart:27` |
| `GenerateCrcController` | Binding | `/GenerateCRC` | `generate_crc_binding.dart` |
| `QrImageController` | Binding | `/GenerateQrImage` | `qr_image_binding.dart` |
| `OtherQrController` | Binding **and** `Get.put` in build | `/OtherQR` | `other_qr_binding.dart`, `other_qr_view.dart:20` |
| `EmvcoPrivateKeyStorageService`, `ClientQrSignatureService`, `EmvcoQrValidationService`, `EmvcoRepository` | `new` inside consumers (not in DI) | Per consumer | various |

### 5.4 Architecture diagram

```mermaid
flowchart TB
  subgraph Presentation["Presentation (GetView / Widgets)"]
    HV[HomeView tabs: Scan, Generate, KnowledgeBase]
    EGV[EmvcoGeneratorView tabs: Merchant QR, Client QR]
    CRCV[GenerateCrcView]
    OQV[OtherQrView]
    QIV[QrImageScreen]
    SHEETS[Bottom sheets and dialogs]
    SW[shared/widgets glass UI and AdBannerWidget]
  end

  subgraph Controllers["GetX Controllers (state + business logic)"]
    SC[ScanController]
    MC[MerchantQrController]
    CC[ClientQrController]
    GCC[GenerateCrcController]
    OQC[OtherQrController]
    QIC[QrImageController]
    KBC[KnowledgeBaseController]
    EGC[EmvcoGeneratorController]
  end

  subgraph Domain["shared/emvco + feature services (pure Dart)"]
    VAL[EmvcoQrValidationService]
    TLV[EmvcoTlvParser]
    CRC[EmvcoCrc / CRC engine]
    PAY[EmvcoPaymentFields]
    GEN[EmvcoCrcGenerator]
    SIG[ClientQrSignatureService]
    REPO[EmvcoRepository]
    SPEC[(EMVCOSpecList hardcoded)]
    INST[(RecipientInstitution lists hardcoded)]
  end

  subgraph Data["Data / Platform"]
    KEYS[EmvcoPrivateKeyStorageService]
    SS[(flutter_secure_storage Keystore/Keychain)]
    TMP[(Temp dir qr_share PNG)]
  end

  subgraph Infra["core/services (network)"]
    ADS[AdService + ConsentService]
    FCM[FirebaseService + NotificationService]
  end

  HV --> SC & KBC
  EGV --> MC & CC & EGC
  CRCV --> GCC
  OQV --> OQC
  QIV --> QIC
  SHEETS --> MC & CC & KEYS
  SW --> ADS

  SC --> REPO & VAL
  MC --> REPO & CRC & PAY
  CC --> REPO & CRC & SIG & KEYS
  GCC --> GEN
  KBC --> REPO
  QIC --> TMP
  VAL --> TLV & CRC & PAY & SIG & KEYS
  GEN --> TLV & CRC
  REPO --> SPEC
  KEYS --> SS

  ADS -. internet .-> AdMob[(Google AdMob / UMP)]
  FCM -. internet .-> Firebase[(Firebase Cloud Messaging)]
```

---

## 6. Functional Module Inventory

There are **11 functional modules**, all present in the source.

### M1. QR Scan and EMVCo Decode
| Aspect | Detail |
|---|---|
| Purpose | Read a QR, decode EMVCo TLV into labelled fields, or show non-EMVCo content |
| Screens | Home → Scan tab (`ScanView`), `_BarcodeScanPage` (camera) |
| Files | `features/scan/**`, `shared/repositories/emvco_repository.dart`, `shared/models/*` |
| User actions | CAMERA, GALLERY, search fields, clear search, Raw Data checkbox, Extract (tags 26–51, 62, 64, 80–99), Back to main data (FAB), tap content to launch, "Show Validation" switch (app-bar menu) |
| Inputs | Camera frame or gallery image; search text; raw text (editable but not re-parsed) |
| Validation | Parse success ⇒ treated as EMVCo (`scan_controller.dart:252-259`). Content type by prefix (`handleContentType`, 155–178). Launch scheme allow-list (180–188); Wi-Fi never auto-launched |
| Calculations | TLV parse; nested template spec lookup |
| Data | Raw string, `List<emvFileds>`, content type, validation status |
| State | `ScanController` Rx fields (lines 24–34) |
| Storage | **In memory only** |
| Depends on | M2 (validation), M5 (public keys, via validation) |
| Status | Complete |

### M2. EMVCo Validation
| Aspect | Detail |
|---|---|
| Purpose | Decide whether a scanned payload is a valid payment QR |
| Files | `shared/emvco/emvco_qr_validation_service.dart`, `emvco_qr_validation_result.dart`, `emvco_payment_fields.dart`, `emvco_tlv_parser.dart`, `emvco_crc.dart`; UI `scan/widgets/emvco_validation_glass_panel.dart` |
| Rules | (1) Tag 00 = `01`, else not EMVCo. (2) Tag 63 present with length 4; CRC match. (3) If tags 80/81 are both present: GUID `bb.org.bb.npsp`, 44+44 Base64 chars → 64 bytes; tag 26 sub 01/02 institution; tag 59 name + tag 26-03 PAN; public key found in **local** secure storage; Ed25519 verify. (4) Payment fields complete (`EmvcoPaymentFields.missing`) |
| Output | `EmvcoValidationStatus` {valid, invalidCrc, invalidSignature, incompletePayment} + `failureReason` code |
| Storage | Reads public keys from secure storage; no writes |
| Status | Complete, but affected by C-1 (CRC) and H-2 (key locality) |

### M3. Merchant QR Generation
| Aspect | Detail |
|---|---|
| Screens | EMVCo Generator → Merchant QR tab; sheets: Tag 26, Tag 62 (+ 62-11 Merchant Channel), Tag 64 |
| Files | `features/merchant_qr/**` |
| Inputs | Root tags 00 (locked `01`), 01 (radio None/11/12), 02–51 (dropdown-added rows), 52–61, 54 (shown if dynamic), 55 (radio) → 56/57, 62 sub-fields 01–11, 64 sub-fields 00–02, 80–98 (dropdown; tag 99 unreachable) |
| Validation | `maxLength` from spec; numeric keyboard for `N` format; `EmvcoPaymentFields.missing` before generation (`merchant_qr_controller.dart:253-272`), bypassable via debug `disableValidation`; merchant channel requires all 3 parts (370–392) |
| Calculations | TLV concatenation over tags 0..99 (`createQrString`, 226–236); sub-template TLV (`applyAdditionalFields`, `applyLanguageTemplate`, `MerchantQrTag26PaymentNetworkState.buildEncodedValue`); upper-casing of sub-values; CRC-16 (238–251) |
| Output | Final payload → `/GenerateQrImage` |
| Storage | In memory (controller), **lost when leaving the EMVCo Generator route** |
| Status | Complete, with defects (C-1, L-5) |

### M4. Client QR Generation and Signing
| Aspect | Detail |
|---|---|
| Screens | EMVCo Generator → Client QR tab; sheets: Tag 26, Tag 27 dialog, Tag 62, Tag 64, Tag 80/81; Keys Required dialog |
| Files | `features/client_qr/**` |
| Defaults | Tag 00 `01`, 01 `11`, **52 `4829` read-only**, tags 80/81 auto-added and non-removable (`client_qr_controller.dart:76-90`) |
| Signature flow | `generateRecipientSignature` (450–531): requires institution type and ID (tag 26), keys present, tag 59 name, tag 26-03 PAN → sign `name+PAN` (whitespace removed) → split into 80-01 / 81-01 |
| Validation before generation | Only that 80/81 are complete (305–327). **Payment-field validation is not applied** (unlike merchant), and the signature is not re-checked against current inputs |
| Storage | In memory, plus a read of keys from secure storage |
| Status | Complete, with design gaps (H-1, M-2) |

### M5. Key Management
| Aspect | Detail |
|---|---|
| Screens | "Generate Keys" bottom sheet (EMVCo Generator ⋮ menu, or from the Keys Required dialog) with institution type/ID pickers |
| Files | `emvco_generator/view/generate_keys_bottom_sheet.dart`, `services/emvco_private_key_storage_service.dart`, `utils/ed25519_*_pem.dart` |
| Actions | Generate private key; generate public key (offers to create the private key first) |
| Rules | Key ID = `institutionTypeCode + institutionIdCode` (`emvco_private_key_storage_service.dart:149-154`); one key pair per institution; no overwrite (throws `…AlreadyExistsException`) |
| Storage | **Persistent** secure storage, keys `ed25519_private_<keyId>` and `ed25519_public_<keyId>`, JSON values; excluded from Android backups |
| Missing | List, delete, rotate, export, import (other institutions' public keys), metadata timestamps |
| Status | Partial |

### M6. CRC Generator Tool
| Aspect | Detail |
|---|---|
| Screen | `/GenerateCRC` (`GenerateCrcView`) |
| Files | `generate_crc_controller.dart`, `shared/emvco/emvco_crc_generator.dart` |
| Validation | Non-empty; ends with `6304`; no existing CRC; no partial CRC; TLV structure parses |
| Output | Payload + CRC → QR Image |
| Status | Complete (inherits C-1) |

### M7. Other QR Generation
| Aspect | Detail |
|---|---|
| Screen | `/OtherQR` |
| Files | `features/other_qr/**` |
| Types | 12 strings (`other_qr_controller.dart:20-33`) |
| Formatting | `TELE PHONE` → `tel:`, `SMS` → `sms:<n>:<msg>`, `EMAIL ADDRESS` → `mailto:`, `EMAIL` → `mailto:?cc&bcc&subject&body` (not URL-encoded). All others are raw input (70–83) |
| Validation | **None** (an empty payload can be generated) |
| Status | Partial |

### M8. QR Image Render and Share
| Aspect | Detail |
|---|---|
| Screen | `/GenerateQrImage` (`QrImageScreen`) |
| Input | `Get.arguments` String |
| Behaviour | `QrImageView` with ECC H + embedded logo; Share → screenshot (×2 pixel ratio) to `getTemporaryDirectory()/qr_share` → `Share.shareXFiles` → delete file |
| Storage | Temporary PNG, deleted in `finally` (`qr_image_controller.dart:42-72`) |
| Status | Complete |

### M9. EMVCo Knowledge Base
| Aspect | Detail |
|---|---|
| Screen | Home → Knowledge Base tab |
| Data | `EMVCOSpecList.SpecList` (root 0–99) |
| Actions | Search by ID/name/comments |
| Status | Complete (root tags only) |

### M10. Ads, Consent, and Privacy
| Aspect | Detail |
|---|---|
| Files | `core/services/ad_service.dart`, `consent_service.dart`, `shared/widgets/ad_banner_widget.dart`, `home/view/privacy_menu_button.dart`, `core/constants/privacy_policy_config.dart` |
| Behaviour | 6 placements; banner only when visible and consented; UMP form at startup; "Ad choices" in privacy dialog; privacy policy opened externally |
| Network | Required |
| Status | Complete on Android |

### M11. Push Notifications
| Aspect | Detail |
|---|---|
| Files | `core/services/firebase_service.dart`, `notification_service.dart` |
| Behaviour | Permission request (once per session); foreground messages shown as local notifications; tap or open with `data._id == 'GOQR'` → `/OtherQR` |
| Network | Required (FCM) |
| Status | Complete (receive only; token not sent anywhere) |

---

## 7. Screen and Navigation Inventory

### 7.1 Full-page screens (6) and tab sub-screens (5)

| # | Screen | File | Route | Purpose | Entry points | Destinations | Auth |
|---|---|---|---|---|---|---|---|
| S1 | Home (tab shell) | `features/home/view/home_view.dart` | `/` (initial) | 3-tab container; Privacy + Scan options in app bar | App launch | Tabs S1a–c, Privacy dialog | None |
| S1a | Scan tab | `features/scan/view/scan_view.dart` | (tab) | Scan/decode/validate | Home tab 0 | S6, external apps (launch) | None |
| S1b | Generate tab | `features/generate/view/generate_view.dart` | (tab) | Hub with 2 buttons | Home tab 1 | S2, S5 | None |
| S1c | Knowledge Base tab | `features/knowledge_base/view/knowledge_base_view.dart` | (tab) | Spec reference | Home tab 2 | — | None |
| S2 | EMVCo Generator | `features/emvco_generator/view/emvco_generator_view.dart` | `/GenerateEMVCO` | 2-tab container; ⋮ menu: Disable Validation (debug), Generate Keys, Generate CRC | S1b "EMV CO" | S2a, S2b, S3, Keys sheet | None |
| S2a | Merchant QR tab | `features/merchant_qr/view/merchant_qr_view.dart` | (tab) | Merchant form | S2 tab 0 | S4, sheets | None |
| S2b | Client QR tab | `features/client_qr/view/client_qr_view.dart` | (tab) | Client form + signature | S2 tab 1 | S4, sheets, Keys sheet | None |
| S3 | Generate CRC | `features/emvco_generator/view/generate_crc_view.dart` | `/GenerateCRC` | CRC tool | S2 menu | S4 | None |
| S4 | QR Image | `features/qr_image/view/qr_image_view.dart` (`QrImageScreen`) | `/GenerateQrImage` | Display + share | S2a, S2b, S3, S5 | OS share sheet; Back | None |
| S5 | Other QR | `features/other_qr/view/other_qr_view.dart` | `/OtherQR` | Generic QR form | S1b "OTHERS"; notification payload `GOQR` | S4 | None |
| S6 | Barcode Scan page | `features/scan/controller/scan_controller.dart:345-378` (`_BarcodeScanPage`) | none (`Get.to`) | Live camera | S1a CAMERA | Returns result to S1a | None |

There is **no authentication** anywhere in the app.

### 7.2 Modal surfaces (bottom sheets and dialogs)

| Surface | File | Opened from |
|---|---|---|
| Privacy dialog | `home/view/privacy_menu_button.dart` | Home app bar |
| Scan options overlay ("Show Validation") | `scan/widgets/scan_glass_options_menu.dart` | Home app bar (Scan tab only) |
| Generate Keys sheet (+ type picker, ID picker, missing-private-key dialog) | `emvco_generator/view/generate_keys_bottom_sheet.dart` | S2 menu, Keys Required dialog |
| Merchant Tag 26 sheet | `merchant_qr/view/merchant_qr_tag26_additional_payment_network_bottom_sheet.dart` | Tag 26 row tap |
| Merchant Tag 62 sheet | `merchant_qr/view/merchant_qr_tag62_additional_data_field_bottom_sheet.dart` | Tag 62 field tap |
| Merchant Channel (62-11) sheet | `merchant_qr/view/merchant_qr_merchant_channel_bottom_sheet.dart` | Tag 62 sheet |
| Merchant Tag 64 sheet | `merchant_qr/view/merchant_qr_tag64_language_template_bottom_sheet.dart` | Tag 64 field tap |
| Client Tag 26 sheet | `client_qr/view/client_qr_additional_payment_network_dialog.dart:14-105` | Tag 26 row tap |
| Client Tag 27 dialog | same file, 107–187 | Tag 27 row tap |
| Client Tag 62 / Tag 64 sheets | `client_qr/view/client_dialogs.dart` | Field tap |
| Client Tag 80/81 sheet | `client_qr/view/client_qr_unreserved_signature_template_dialog.dart` | Field tap |
| Keys Required dialog | `client_qr/view/client_qr_keys_required_dialog.dart` | Generate Signature |
| Signature dialog | `client_qr/view/client_qr_signature_dialog.dart` | **Never opened (dead code)** |

### 7.3 Navigation flow

```mermaid
flowchart LR
  Launch([App launch]) --> Home["/ Home"]
  Notif([FCM tap with _id = GOQR]) --> Other
  Home --> ScanTab[Scan tab]
  Home --> GenTab[Generate tab]
  Home --> KB[Knowledge Base tab]
  Home --> Privacy{{Privacy dialog}}
  Privacy -.-> UMP{{UMP Ad choices form}}
  Privacy -.-> Web([External browser: privacy policy])

  ScanTab -->|CAMERA Get.to| Cam[_BarcodeScanPage]
  Cam -->|Get.back result| ScanTab
  ScanTab -->|GALLERY| Picker([OS image picker])
  ScanTab -->|tap content| Ext([External app: http, tel, sms, mailto, geo])

  GenTab -->|EMV CO| EG["/GenerateEMVCO"]
  GenTab -->|OTHERS| Other["/OtherQR"]

  EG --> MQ[Merchant QR tab]
  EG --> CQ[Client QR tab]
  EG -->|menu Generate CRC| CRC["/GenerateCRC"]
  EG -->|menu Generate Keys| Keys{{Generate Keys sheet}}
  CQ -->|keys missing| KR{{Keys Required dialog}} --> Keys

  MQ -->|Generate| IMG["/GenerateQrImage"]
  CQ -->|Generate| IMG
  CRC -->|Generate CRC| IMG
  Other -->|Generate| IMG
  IMG -->|SHARE| Share([OS share sheet])
```

---

## 8. Business Workflows

### W1. Scan and validate a QR

| Step | Detail |
|---|---|
| 1 Initiation | `ScanView` CAMERA → `ScanController.scanFromCamera()` (`scan_controller.dart:230`), or GALLERY → `scanFromGallery()` (281) |
| 2 Input | Barcode `rawValue` from `MobileScanner.onDetect` (363–374) or `MobileScannerController.analyzeImage(path)` (288–301) |
| 3 Validation | `_processScanResult` (245): `EmvcoRepository.extractEmvcoInformation(data,'Root')`. If it throws (`int.parse`/`substring`), the content is treated as non-EMVCo → `handleContentType()` |
| 4 Processing | `_runEmvcoValidation` → `EmvcoQrValidationService.validate` (27–80) |
| 5 Rules | Tag 00 = `01` → CRC → signature (80/81) → payment fields |
| 6 Storage | Rx fields in memory only |
| 7 Retrieval | Views read `fieldDetails`, `emvcoValidationStatus` |
| 8 Display | `ListView` of `CardComponent`s; `EmvcoValidationGlassPanel` if "Show Validation" is on; raw `TextFormField` if Raw is checked |
| 9 Errors | Camera cancelled → shows the previous text as non-EMVCo (233–239); gallery `MobileScannerBarcodeException` / `UnsupportedError` → non-EMVCo state; no image → field cleared silently; extract errors → toast (only `extractAdditional` has try/catch) |

```mermaid
flowchart TD
  A[User taps CAMERA or GALLERY] --> B{Barcode found?}
  B -- no --> B1[Show previous text as plain QR / clear]
  B -- yes --> C[_processScanResult]
  C --> D{extractEmvcoInformation parses?}
  D -- throws --> E[Non-EMVCo: handleContentType -> URL/EMAIL/TEL/WIFI/...]
  E --> E1[Tap content -> launchContent with scheme allow-list]
  D -- ok --> F[isValidEmvco = true, show field list]
  F --> G[EmvcoQrValidationService.validate]
  G --> H{Tag00 == 01?}
  H -- no --> H1[No validation panel]
  H -- yes --> I{CRC matches?}
  I -- no --> X1[Status: Invalid CRC]
  I -- yes --> J{Tags 80 and 81?}
  J -- none --> P
  J -- one only --> X2[Status: Invalid signature]
  J -- both --> K[Parse 80/81, GUID, 44+44 Base64, tag26 institution, tag59 + 26-03]
  K --> L{Public key in LOCAL secure storage?}
  L -- no --> X2
  L -- yes --> M{Ed25519 verify name+PAN}
  M -- fail --> X2
  M -- ok --> P{Payment fields complete?}
  P -- no --> X3[Status: CRC valid, payment fields incomplete]
  P -- yes --> V[Status: Valid payment QR]
```

### W2. Generate a Merchant QR

| Step | Detail |
|---|---|
| 1 | `MerchantQrView` (S2a); controller created by `Get.put` in `build` |
| 2 | User fills root fields, adds 02–51 rows via dropdown (`addMerchantField`, 108–115), opens sheets for 26/62/64 |
| 3 | Spec `maxLength`; sub-sheets compose nested TLV into `liControllers[26|62|64]`; on Generate, `attemptGenerateMerchantQr()` → `EmvcoPaymentFields.missing` (unless `disableValidation`) |
| 4 | `buildFinalQr()` = `createQrString()` + `generateCrc()` (296–299) |
| 5 | TLV `ID + len(2) + value` for each non-empty tag 0..99, then `6304`, then CRC-16/CCITT-FALSE |
| 6 | Not stored; passed as a route argument |
| 7–8 | `QrImageScreen` renders it |
| 9 | Missing fields → long toast listing them; duplicate field → toast |

```mermaid
flowchart TD
  A[Merchant QR tab] --> B[Fill tags / add 02-51 / sheets 26, 62, 62-11, 64]
  B --> C[Sheet Save -> buildEncodedValue -> liControllers tag]
  C --> D[Tap Generate]
  D --> E{disableValidation debug?}
  E -- no --> F{EmvcoPaymentFields.missing empty?}
  F -- no --> G[Toast list of missing fields]
  F -- yes --> H
  E -- yes --> H[createQrString tags 00..99 + 6304]
  H --> I[generateCrc CRC-16/CCITT-FALSE]
  I --> J["Get.toNamed /GenerateQrImage with payload"]
  J --> K[Render QR ECC-H + logo] --> L[Share PNG via temp file]
```

### W3. Generate keys, sign, and generate a Client QR

| Step | Detail |
|---|---|
| 1 | `ClientQrView` (S2b). The controller pre-fills 00/01/52 and auto-adds 80/81 |
| 2 | User selects institution type and ID and enters PAN in the Tag 26 sheet; enters tag 59 (Recipient Name) |
| 3 | `generateRecipientSignature` checks institution, keys, name, PAN, and 80/81 presence |
| 4 | `EmvcoPrivateKeyStorageService.readKeyPair` → `ClientQrSignatureService.signPayloadWithKeyPair` |
| 5 | Payload = name + PAN with all whitespace removed; Ed25519; 64 bytes → 88-char Base64 → 2 × 44 |
| 6 | Parts written into the tag 80/81 states and `liControllers[80/81]` (memory) |
| 7–8 | Generate → `validateClientQrBeforeGeneration` (80/81 complete) → `buildFinalQr` → QR Image |
| 9 | Missing keys → Keys Required dialog → Generate Keys sheet; other errors → toast "Failed to generate signature." |

```mermaid
sequenceDiagram
  actor U as User
  participant V as ClientQrView
  participant C as ClientQrController
  participant K as EmvcoPrivateKeyStorageService
  participant S as flutter_secure_storage
  participant G as ClientQrSignatureService
  U->>V: Fill tag 26 (type, id, PAN) and tag 59
  U->>V: Generate Signature
  V->>C: generateRecipientSignature(context)
  C->>K: hasPrivateKey / hasPublicKey(type, id)
  K->>S: read ed25519_private_<id>, ed25519_public_<id>
  alt keys missing
    C-->>U: Keys Required dialog -> Generate Keys sheet
    U->>K: generateAndStorePrivateKey / deriveAndStorePublicKey
    K->>S: write JSON {keyId, PEM, institution...}
  else keys present
    C->>K: readKeyPair
    K->>S: read private PEM
    C->>G: signPayloadWithKeyPair(name, PAN, keyPair)
    G-->>C: part1 (44), part2 (44)
    C->>C: tag80/81 = 00 bb.org.bb.npsp + 01 part
  end
  U->>V: Generate
  V->>C: attemptGenerateClientQr -> buildFinalQr
  C-->>V: payload + CRC -> /GenerateQrImage
```

### W4. CRC tool
`GenerateCrcView` → `GenerateCrcController.generateCrc()` (`generate_crc_controller.dart:32-50`) → `EmvcoCrcGenerator.generate` (normalise whitespace → reject empty / existing CRC / partial CRC / missing `6304` / bad TLV) → `EmvcoCrc.calculate` → QR Image. Errors are shown as a long toast.

### W5. Other QR
`OtherQrView` → `OtherQrController.generateQr()` → `getQrContent` (prefix by type) → QR Image. No validation.

### W6. Startup, consent, and notifications
`main()` → Firebase → local notifications → UMP consent (blocks up to ~55 s worst case, `consent_service.dart:75-86`) → ads → `runApp` → `InitialBinding` → `FirebaseService.init()` (permission prompt, listeners) → `HomeController.onInit` requests permission again (deduped per session).

---

## 9. State Management Analysis

| Mechanism | Where | Notes |
|---|---|---|
| `RxBool/RxString/RxnString/Rxn<T>` | Scan, merchant, client, generator controllers | Fine-grained `Obx` rebuilds |
| `RxList<emvFileds>` / `RxList<EMVSpec>` | Scan, KB | `fieldDetails` + `tempFieldDetails` (search buffer) |
| **`RxList<Widget>`** | `merchant_qr_controller.dart:55-56`, `client_qr_controller.dart:63-64` | Widgets stored in controller state. The widget key is used as the identity of "which tags are added" (`w.key == Key(id)`). This couples state with UI and **cannot be serialised**; the "added tags" set must be derived differently for persistence |
| `List<TextEditingController>(100)` | Merchant and client controllers | Index = EMVCo tag. This is the de-facto form model |
| Plain mutable classes holding `TextEditingController`s | `*Tag26PaymentNetworkState`, `ClientQrAdditionalPaymentNetworkState`, `ClientQrUnreservedSignatureTemplateState`, `MerchantQrMerchantChannelState` | UI-bound "models" |
| `StatefulWidget` + `setState` | Home tabs, keys sheet, pickers, ad banner | Local UI state |
| `ChangeNotifier` | `AdService`, `AdBannerSlot` | Listened to by `AdBannerWidget` |
| Global mutable variable | `core/constants/app_constants.dart:5` (`disableValidation`) | Read by views at build time; not reactive (toggling does not rebuild already-built merchant/client forms) |

**Lifetime:** controllers registered with `Get.put` inside a route's `build` are disposed by GetX SmartManagement when that route is removed. Therefore **all Merchant/Client form inputs are discarded when the user leaves `/GenerateEMVCO`** [Verified by GetX semantics; not runtime-tested]. The scan result lives for the Home route (the app lifetime) but not across restarts.

---

## 10. Existing Data Storage Analysis

| # | Mechanism | What | Where | Create | Read | Update | Delete | Survives restart | Needs internet | Migrate to SQLite? |
|---|---|---|---|---|---|---|---|---|---|---|
| D1 | Hardcoded catalogue | EMVCo spec: root 100, tag 62 100, tag 64 100, 26–51 100, 80–99 100 | `shared/models/emvco_spec_list.dart` (constructor) | `EMVCOSpecList()` per repository instance (4+ copies in memory) | `GetSpecByIndex` | Code change only | — | Yes (code) | No | **No** (keep as code; optional later if editable) |
| D2 | Hardcoded lists | Institution types (00–99; 6 labelled), institution IDs (5 banks), merchant channel options | `shared/models/recipient_institution_*.dart`, `merchant_qr/models/merchant_qr_merchant_channel_options.dart` | const | `findByCode` | Code change | — | Yes | No | **Optional** (only if users/admins must maintain the bank list) |
| D3 | Hardcoded constants | GUIDs `bd.org.bb.npsb`, `bb.org.bb.npsp`; MCC `4829`; AdMob IDs; privacy URL | various | — | — | — | — | Yes | — | No |
| D4 | **Secure storage** | Ed25519 private key record (JSON: keyId, logicalFilename, privateKeyPem, institutionTypeCode, institutionIdCode); public key record (JSON adds privateKeyAlias, publicKeyAlias, algorithm) | Android Keystore-backed EncryptedSharedPreferences / iOS Keychain (`first_unlock`) via `flutter_secure_storage`; keys `ed25519_private_<id>`, `ed25519_public_<id>` | `generateAndStorePrivateKey`, `deriveAndStorePublicKey` | `readStoredPrivateKey`, `readStoredPublicKey`, `readKeyPair`, `has*` | **Not supported** (throws AlreadyExists) | **Not supported** | **Yes**, but **excluded from cloud backup and device transfer** (`res/xml/backup_rules.xml`, `data_extraction_rules.xml`) → lost on uninstall or new device | No | **Private key: NO (must stay in secure storage). Public key + metadata: YES (index/listing)** |
| D5 | In-memory controller state | Scan payload, decoded fields, validation result, search, raw toggle, "Show Validation" | `ScanController` | On scan | Views | On rescan | Overwritten | **No** | No | **Yes** (scan history; settings) |
| D6 | In-memory form state | 100 tag values + sub-template fields + selected tags + signature parts | `MerchantQrController`, `ClientQrController` | Typing | Views | Typing | Clear actions / route pop | **No** (lost on leaving the route) | No | **Yes** (drafts/templates) |
| D7 | Route argument | Final QR payload | `Get.arguments` → `QrImageController.qrString` | Navigation | View | — | Route pop | **No** | No | **Yes** (generated history) |
| D8 | Temp file | Screenshot PNG | `getTemporaryDirectory()/qr_share/*.png` | `captureAndSave` | Share sheet | — | Deleted in `finally` and before each share | Not intended | No | **No** (keep) |
| D9 | Global variable | `disableValidation` | `app_constants.dart` | — | Views/controllers | Debug toggle | — | No | No | No (debug-only) |
| D10 | Platform clipboard | Pasted payload (CRC tool), copied signature (dead dialog) | OS | — | `Clipboard.getData` | — | — | OS-managed | No | No |
| D11 | SDK-managed storage | UMP consent state, AdMob, FCM token/settings | Google SDK internal storage | SDK | SDK | SDK | SDK | Yes | Yes for refresh | **No** (SDK-owned) |
| — | SharedPreferences / Hive / SQLite / Firebase DB / Supabase / REST | — | — | — | — | — | — | — | — | **None exist** [Verified: no such packages in `pubspec.yaml`] |

**Data that currently disappears:**

- Every scan and its validation result (on rescan or restart).
- Every merchant/client form (on leaving the EMVCo Generator screen or restart).
- Every generated payload (on leaving the QR Image screen).
- "Show Validation" preference (on restart).
- Other QR inputs (on leaving `/OtherQR`).
- Keys (on uninstall or device change, by design of the backup exclusion; no export path exists).

**History note:** the committed HEAD `pubspec.yaml` declares `dart_amqp: ^0.3.1`, and `lib/core/services/rabbitmq_service.dart` is deleted in the working tree. A RabbitMQ (remote broker) integration therefore existed previously and has been removed in uncommitted changes. [Verified via `git show HEAD:pubspec.yaml`, `git status`]

---

## 11. Data Model and Entity Inventory

### 11.1 Existing entities (19 classes)

| # | Entity | File | Fields (type) | Required / defaults | Identifier | Serialization | Relationships | CRUD |
|---|---|---|---|---|---|---|---|---|
| E1 | `EMVSpec` | `shared/models/emv_spec.dart` | Id, Name, Format, Length, Presence, Comments (all `String`) | All required | `Id` (equality/hash on Id only) | `fromJson/toJson/copyWith` | Owned by `EMVCOSpecList` | Read only |
| E2 | `emvFileds` (sic) | `shared/models/emv_field.dart` | tag, length, value (`String`), specification (`EMVSpec`) | Positional required | tag (within one parse) | `fromJson/toJson/copyWith` | → E1 | Created by parser |
| E3 | `EMVCOSpecList` | `shared/models/emvco_spec_list.dart` | SpecList, AdditionalSpecList, LanguageTemplate, MerchantAccountInfo, UnreservedTemplates (`List<EMVSpec>`) | Built in constructor | — | none | 1..* E1 | Read only (`AddTag` is an empty stub) |
| E4 | `RecipientInstitutionType` | `shared/models/recipient_institution_types.dart` | code (2-digit), label | required | code | none | Referenced by tag 26-01, key ID | Read only |
| E5 | `RecipientInstitutionId` | `shared/models/recipient_institution_ids.dart` | code (4-digit), name | required | code | none | Referenced by tag 26-02, key ID | Read only |
| E6 | `MerchantQrMerchantChannelOption` | `merchant_qr/models/merchant_qr_merchant_channel_options.dart` | code (1 char), label | required | code (per list) | none | 3 lists: media, location, presence | Read only |
| E7 | `MerchantQrMerchantChannelState` | `merchant_qr/models/merchant_qr_merchant_channel_state.dart` | mediaCode, transactionLocationCode, merchantPresenceCode (`String?`) | null | — | `generatedValue` (3 chars), `hydrateFromChannelValue` | → E6 | In memory |
| E8 | `MerchantQrTag26PaymentNetworkState` | `merchant_qr/models/merchant_qr_tag26_payment_network_state.dart` | 4 `TextEditingController`: GUID (default `bd.org.bb.npsb`), institution type, institution id, PAN | GUID fixed | — | `buildEncodedValue()` → TLV | → E4, E5 | In memory |
| E9 | `ClientQrTag26PaymentNetworkState` | `client_qr/models/client_qr_tag26_payment_network_state.dart` | Identical to E8 | | | | | |
| E10 | `ClientQrAdditionalPaymentNetworkState` | `client_qr/models/client_qr_additional_payment_network_state.dart` | 9 `TextEditingController` (Tag 62-style 01–09) | empty | — | `buildEncodedValue()` | Used for **tag 27** | In memory |
| E11 | `ClientQrUnreservedSignatureTemplateState` | `client_qr/models/client_qr_unreserved_signature_template_state.dart` | GUID (default `bb.org.bb.npsp`), signaturePart | `isComplete` = GUID ok and 44 chars | — | `buildEncodedValue()` | tags 80/81 | In memory |
| E12 | `EmvcoStoredPrivateKeyRecord` | `emvco_generator/services/emvco_private_key_storage_service.dart:56-88` | keyId, logicalFilename, privateKeyPem, institutionTypeCode, institutionIdCode | all required | keyId = type+id | `toJson/fromJson` | 1:1 E13 | Create, Read |
| E13 | `EmvcoStoredPublicKeyRecord` | same file 90–134 | keyId, logicalFilename, publicKeyPem, institutionTypeCode, institutionIdCode, privateKeyAlias, publicKeyAlias, algorithm (default `Ed25519`) | | keyId | `toJson/fromJson` | 1:1 E12 | Create, Read |
| E14 | `EmvcoPrivateKeyGenerationResult` | same file 18–26 | keyId, logicalFilename | | | none | | Return value |
| E15 | `EmvcoPublicKeyGenerationResult` | same file 46–54 | keyId, logicalFilename | | | none | | Return value |
| E16 | `ClientQrSignatureParts` | `client_qr/services/client_qr_signature_service.dart:5-15` | signatureBase64 (88), part1 (44), part2 (44) | | | none | → E11 | Return value |
| E17 | `EmvcoQrValidationResult` (+ enum `EmvcoValidationStatus`) | `shared/emvco/emvco_qr_validation_result.dart` | isEmvco, isValid, crcValid, signaturePresent (`bool`), signatureValid (`bool?`), paymentFieldsValid (default false), failureReason (`String?`) | | | none | | Return value |
| E18 | `EmvcoCrcGenerationOutput` | `shared/emvco/emvco_crc_generator.dart:4-14` | dataForCrc, crc, completePayload | | | none | | Return value |
| E19 | `crcParameters` | `shared/crc/crcParameters.dart` | name, check, init, poly, refIn, refOut, xorOut, hashSize | | name | none | | Config |

**Implicit entity (not a class):** the **EMVCo payload form**, which is `liControllers[0..99]` plus sub-template inputs plus the set of added tag rows. It is the most important entity for persistence, and it has no model class today.

### 11.2 Existing ERD (logical)

```mermaid
erDiagram
  EMVCO_SPEC_LIST ||--o{ EMV_SPEC : contains
  EMV_FIELD }o--|| EMV_SPEC : "described by"
  RECIPIENT_INSTITUTION_TYPE ||--o{ STORED_PRIVATE_KEY : "type code part of keyId"
  RECIPIENT_INSTITUTION_ID ||--o{ STORED_PRIVATE_KEY : "id code part of keyId"
  STORED_PRIVATE_KEY ||--o| STORED_PUBLIC_KEY : "derives (same keyId)"
  TAG26_STATE }o--|| RECIPIENT_INSTITUTION_TYPE : selects
  TAG26_STATE }o--|| RECIPIENT_INSTITUTION_ID : selects
  SIGNATURE_TEMPLATE_STATE }o--|| STORED_PRIVATE_KEY : "signed with (runtime)"
  MERCHANT_CHANNEL_STATE }o--|| MERCHANT_CHANNEL_OPTION : selects

  EMV_SPEC { string Id PK string Name string Format string Length string Presence string Comments }
  EMV_FIELD { string tag string length string value }
  STORED_PRIVATE_KEY { string keyId PK string privateKeyPem string institutionTypeCode string institutionIdCode }
  STORED_PUBLIC_KEY { string keyId PK string publicKeyPem string algorithm string privateKeyAlias string publicKeyAlias }
  RECIPIENT_INSTITUTION_TYPE { string code PK string label }
  RECIPIENT_INSTITUTION_ID { string code PK string name }
```

Proposed future entities are shown separately in §14.

---

## 12. Dependency Analysis

| Package | Constraint | Purpose | Used in | Internet | External service | Essential | Offline conflict |
|---|---|---|---|---|---|---|---|
| `get` | ^4.7.2 | State, DI, routing, dialogs | Everywhere | No | No | Yes | No |
| `mobile_scanner` | ^7.0.1 | Camera + image barcode decode | `scan_controller.dart` | No (on-device ML Kit / Vision) | No | Yes | No |
| `qr_flutter` | ^4.1.0 | QR rendering | `qr_image_view.dart` | No | No | Yes | No |
| `screenshot` | ^3.0.0 | Capture QR widget as PNG | `qr_image_*` | No | No | Yes (share) | No |
| `share_plus` | ^11.0.0 | OS share sheet | `qr_image_controller.dart` | No | No | Yes | No |
| `path_provider` | ^2.1.5 | Temp dir | `qr_image_controller.dart` | No | No | Yes | No (also needed for a SQLite path) |
| `image_picker` | ^1.1.2 | Gallery | `scan_controller.dart` | No | No | Yes | No |
| `fluttertoast` | ^8.2.12 | Toast messages | 6+ controllers/sheets | No | No | Replaceable | No |
| `url_launcher` | ^6.3.1 | Open scanned links, privacy policy | `scan_controller.dart`, `privacy_menu_button.dart` | Target-dependent | No | Yes | No |
| `font_awesome_flutter` | ^11.0.0 | One icon (`angleDown`) | merchant/client/other views | No | No | **Redundant** (Material has `expand_more`) | No |
| `cryptography` | ^2.7.0 | Ed25519; `HashSink` type in `crc.dart` | key storage, signature, validation, `crc.dart:3,129` | No | No | Yes | No |
| `flutter_secure_storage` | ^10.3.1 | Key storage | `emvco_private_key_storage_service.dart` | No | No | Yes | No |
| `firebase_core` | ^3.13.0 | Firebase init | `main.dart`, services | Yes | Firebase | Only for push | **Yes**: startup awaits init; no try/catch |
| `firebase_messaging` | ^15.2.5 | Push | `firebase_service.dart`, `notification_service.dart` | Yes | FCM | Optional | Yes (feature unavailable offline; init itself works offline on Android) |
| `flutter_local_notifications` | ^19.0.0 | Display foreground push | `notification_service.dart` | No | No | Only with FCM | No |
| `google_mobile_ads` | ^6.0.0 | Banners + UMP consent | `ad_service.dart`, `consent_service.dart`, `ad_banner_widget.dart` | Yes | AdMob | Business (revenue) | Degrades gracefully (timeouts/catch) |
| `cupertino_icons` | ^1.0.8 | iOS icon font | **Not referenced** in `lib/` | No | No | **Unused** | No |
| `flutter_lints` (dev) | ^6.0.0 | Lints | `analysis_options.yaml` | — | — | Dev | — |

**Unused or redundant (not removed):** `cupertino_icons` (unused); `font_awesome_flutter` (a single icon); `cryptography` in `crc.dart` (imported only to declare the unimplemented `newSink()`); assets `qr.png`, `qrembed.png`, `asthalogo.jpeg` (declared, unused).

---

## 13. Offline Capability Assessment

| Category | Features |
|---|---|
| **Already work offline** [static analysis] | Scan (camera/gallery), decode, search, raw view, Knowledge Base, Merchant QR, Client QR, key generation/storage, signing, signature verification (same-device keys), CRC tool, Other QR, QR rendering, sharing via local apps |
| **Require internet** | Ads/UMP consent, push notifications, opening scanned `http(s)` links and the privacy policy |
| **Depend on remote APIs** | Only Google AdMob/UMP and Firebase Cloud Messaging. **No application REST API or backend.** |
| **Use temporary data** | All scan results, all form inputs, generated payloads, settings, share PNG |
| **Need persistent local storage (currently missing)** | Scan history, generated QR history, merchant/client drafts and templates, key inventory metadata, user preferences |
| **Cannot reasonably work without external services** | Push notifications; ad revenue; **cross-device signature verification** (needs a trusted public-key distribution mechanism, see H-2) |
| **Startup behaviour offline** | UMP consent info request times out after 10 s and the form load after 45 s (`consent_service.dart:75-86`). [Assumption] The first offline launch may show a delay before `runApp`, because `main()` awaits consent before running the app |

**Limits of converting to a serverless local-first architecture:**

1. Trusted public keys of *other* institutions cannot be obtained without some import or distribution channel (QR/file import is a serverless option).
2. Data is confined to one device unless export/backup is added; keys are deliberately not backed up.
3. Ads and FCM remain online-only and should stay optional.

---

## 14. Proposed SQLite Database Schema

> **[Recommendation]**: not implemented. Every table maps to a concrete in-memory structure found in this audit (cited). Private key material is **intentionally excluded** from SQLite and stays in `flutter_secure_storage`.

### 14.1 Design principles

- Store the **final payload string** as the source of truth for QR codes (it is what the app renders and validates). Store decomposed tags only where search or editing needs them.
- Persist **form drafts** as tag → value rows, because the current form model is `liControllers[0..99]` (index = tag), plus nested sub-template inputs.
- Persist **key metadata and public keys**, not private keys.
- Keep reference data (EMVCo spec, channel options) in code. Institution lists are optional tables (see open question Q-3).

### 14.2 Tables

```sql
-- schema_version handled by PRAGMA user_version (or drift's schemaVersion)

-- 1. Generated QR history  (source: Get.arguments payload in QrImageController, all 4 generators)
CREATE TABLE generated_qr (
  id               INTEGER PRIMARY KEY AUTOINCREMENT,
  qr_kind          TEXT    NOT NULL CHECK (qr_kind IN ('MERCHANT','CLIENT','CRC_TOOL','OTHER')),
  other_qr_type    TEXT    NULL,           -- 'URL','SMS','EMAIL',... when qr_kind='OTHER'
  payload          TEXT    NOT NULL,       -- exact string rendered
  crc              TEXT    NULL CHECK (crc IS NULL OR length(crc) = 4),
  merchant_name    TEXT    NULL,           -- denormalised tag 59 for list display/search
  merchant_city    TEXT    NULL,           -- tag 60
  amount           TEXT    NULL,           -- tag 54 (string, as in EMVCo)
  currency         TEXT    NULL,           -- tag 53
  signing_key_id   TEXT    NULL REFERENCES signing_key(key_id) ON DELETE SET NULL,
  source_draft_id  INTEGER NULL REFERENCES qr_draft(id) ON DELETE SET NULL,
  label            TEXT    NULL,           -- user-given name
  is_favorite      INTEGER NOT NULL DEFAULT 0 CHECK (is_favorite IN (0,1)),
  created_at       INTEGER NOT NULL        -- epoch millis UTC
);
CREATE INDEX idx_generated_qr_created ON generated_qr(created_at DESC);
CREATE INDEX idx_generated_qr_kind    ON generated_qr(qr_kind, created_at DESC);
CREATE INDEX idx_generated_qr_fav     ON generated_qr(is_favorite) WHERE is_favorite = 1;

-- 2. Scan history  (source: ScanController.barcode / contentType / emvcoValidationStatus)
CREATE TABLE scan_record (
  id                   INTEGER PRIMARY KEY AUTOINCREMENT,
  raw_payload          TEXT    NOT NULL,
  source               TEXT    NOT NULL CHECK (source IN ('CAMERA','GALLERY')),
  is_emvco             INTEGER NOT NULL CHECK (is_emvco IN (0,1)),
  content_type         TEXT    NULL,      -- 'URL','EMAIL','WIFI',... for non-EMVCo
  validation_status    TEXT    NULL CHECK (validation_status IN
                         ('VALID','INVALID_CRC','INVALID_SIGNATURE','INCOMPLETE_PAYMENT')),
  failure_reason       TEXT    NULL,      -- EmvcoQrValidationFailureReason code
  crc_valid            INTEGER NULL,
  signature_present    INTEGER NULL,
  signature_valid      INTEGER NULL,
  merchant_name        TEXT    NULL,      -- tag 59 (search/display)
  validator_version    INTEGER NOT NULL DEFAULT 1, -- lets old rows be re-validated after CRC fix
  scanned_at           INTEGER NOT NULL
);
CREATE INDEX idx_scan_record_scanned ON scan_record(scanned_at DESC);
CREATE INDEX idx_scan_record_status  ON scan_record(validation_status);

-- 3. Merchant/Client form drafts & reusable templates  (source: liControllers[0..99] + sub-states)
CREATE TABLE qr_draft (
  id              INTEGER PRIMARY KEY AUTOINCREMENT,
  qr_kind         TEXT    NOT NULL CHECK (qr_kind IN ('MERCHANT','CLIENT')),
  name            TEXT    NOT NULL,
  is_template     INTEGER NOT NULL DEFAULT 0 CHECK (is_template IN (0,1)),
  initiation_method TEXT  NULL CHECK (initiation_method IN ('','11','12')),
  tip_indicator   TEXT    NULL CHECK (tip_indicator IN ('','01','02','03')),
  created_at      INTEGER NOT NULL,
  updated_at      INTEGER NOT NULL
);
CREATE INDEX idx_qr_draft_kind ON qr_draft(qr_kind, updated_at DESC);

-- root-level tag values (liControllers index == tag)
CREATE TABLE qr_draft_tag (
  draft_id   INTEGER NOT NULL REFERENCES qr_draft(id) ON DELETE CASCADE,
  tag        TEXT    NOT NULL CHECK (length(tag) = 2),   -- '00'..'99'
  value      TEXT    NOT NULL,
  PRIMARY KEY (draft_id, tag)
);

-- nested sub-template inputs, so sheets can be re-hydrated
-- (tag26: 00..03, tag27: 01..09, tag62: 01..11, tag64: 00..02, tag80/81: 00..01)
CREATE TABLE qr_draft_subtag (
  draft_id    INTEGER NOT NULL REFERENCES qr_draft(id) ON DELETE CASCADE,
  parent_tag  TEXT    NOT NULL CHECK (length(parent_tag) = 2),
  sub_tag     TEXT    NOT NULL CHECK (length(sub_tag) = 2),
  value       TEXT    NOT NULL,
  PRIMARY KEY (draft_id, parent_tag, sub_tag)
);

-- 4. Signing key inventory (metadata + PUBLIC key only)  (source: EmvcoStoredPublicKeyRecord)
CREATE TABLE signing_key (
  key_id                 TEXT    PRIMARY KEY,          -- institutionTypeCode || institutionIdCode
  institution_type_code  TEXT    NOT NULL CHECK (length(institution_type_code) = 2),
  institution_id_code    TEXT    NOT NULL,
  algorithm              TEXT    NOT NULL DEFAULT 'Ed25519',
  public_key_pem         TEXT    NULL,                 -- NULL until public key derived
  private_key_alias      TEXT    NOT NULL,             -- 'ed25519_private_<key_id>' in secure storage
  public_key_alias       TEXT    NULL,
  origin                 TEXT    NOT NULL DEFAULT 'LOCAL' CHECK (origin IN ('LOCAL','IMPORTED')),
  status                 TEXT    NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE','REVOKED')),
  created_at             INTEGER NOT NULL,
  UNIQUE (institution_type_code, institution_id_code)
);

-- 5. User preferences  (source: ScanController.showValidation, future settings)
CREATE TABLE app_setting (
  key    TEXT PRIMARY KEY,
  value  TEXT NOT NULL
);

-- 6. OPTIONAL reference data (only if institution list must be user/admin-maintained; see Q-3)
CREATE TABLE institution (
  code        TEXT PRIMARY KEY,          -- '0060'
  name        TEXT NOT NULL,
  is_builtin  INTEGER NOT NULL DEFAULT 1
);
```

`PRAGMA foreign_keys = ON;` must be enabled per connection.

### 14.3 Proposed ERD (future)

```mermaid
erDiagram
  QR_DRAFT ||--o{ QR_DRAFT_TAG : "root tags"
  QR_DRAFT ||--o{ QR_DRAFT_SUBTAG : "nested inputs"
  QR_DRAFT ||--o{ GENERATED_QR : "generated from"
  SIGNING_KEY ||--o{ GENERATED_QR : "signed client QR"
  INSTITUTION ||--o{ SIGNING_KEY : "optional FK on id code"

  QR_DRAFT { int id PK string qr_kind string name int is_template int updated_at }
  QR_DRAFT_TAG { int draft_id PK string tag PK string value }
  QR_DRAFT_SUBTAG { int draft_id PK string parent_tag PK string sub_tag PK string value }
  GENERATED_QR { int id PK string qr_kind string payload string crc string signing_key_id FK int created_at }
  SCAN_RECORD { int id PK string raw_payload string source int is_emvco string validation_status int scanned_at }
  SIGNING_KEY { string key_id PK string institution_type_code string institution_id_code string public_key_pem string origin string status }
  APP_SETTING { string key PK string value }
  INSTITUTION { string code PK string name }
```

---

## 15. SQLite Integration Readiness

| Question | Assessment |
|---|---|
| Entities to store | `generated_qr`, `scan_record`, `qr_draft` (+ tag/subtag), `signing_key` (metadata + public key), `app_setting`; optionally `institution` |
| Reusable models | `EmvcoQrValidationResult` (map to `scan_record` columns), `EmvcoStoredPublicKeyRecord` (already `toJson/fromJson`, maps 1:1 to `signing_key`), `RecipientInstitution*` (codes), `EMVSpec` (unchanged) |
| Models needing change or new classes | The form needs a **pure data model** (for example `QrDraft { kind, Map<String,String> tags, Map<String,Map<String,String>> subtags }`) decoupled from `TextEditingController`. The `*State` classes need `toMap/fromMap` or hydrate methods. `RxList<Widget>` must be replaced by a derivable set of added tags (from non-empty tag values) |
| Modules needing persistence | M1 (scan history), M3/M4 (drafts, history), M5 (key inventory), M6/M7/M8 (generated history), settings |
| Functions to integrate | `ScanController._processScanResult` / `_runEmvcoValidation` (insert scan); `MerchantQrView`/`ClientQrView` Generate handlers and `GenerateCrcController.generateCrc` / `OtherQrController.generateQr` (insert generated) — **or centrally in `QrImageController.onInit`** (requires passing `qr_kind` as a structured argument instead of a bare String); `EmvcoPrivateKeyStorageService.generateAndStorePrivateKey` / `deriveAndStorePublicKey` (upsert `signing_key`); `ScanController.setShowValidation` (setting) |
| Screens that must read SQLite | New History screen(s), new Drafts/Templates picker in the Merchant/Client tabs, new Key Inventory screen, Scan tab (restore last result optionally), Scan options (persisted toggle) |
| Unchanged storage | Private keys in secure storage; temp share PNG; EMVCo spec catalogue in code; SDK-managed consent/FCM storage |
| Replaceable storage | In-memory scan/form/payload state (persist); the global `disableValidation` stays debug-only |
| sqflite vs drift | **Recommend drift** (with `sqlite3_flutter_libs`). Reasons: (1) type-safe queries and compile-time SQL checks suit a schema with CHECK constraints and composite keys; (2) built-in, testable migrations (`schemaVersion`, `MigrationStrategy`, schema dumps); (3) **in-memory `NativeDatabase.memory()` runs in plain `flutter test`**, which matches the existing pure-Dart unit-test style (§18); (4) reactive `watch()` streams map naturally to GetX `Rx`/`bindStream`; (5) supports Android, iOS, macOS, Windows, Linux (and web via WASM) if desktop is ever enabled. Cost: `build_runner` code generation, which the project does not use today. **sqflite** is acceptable if the team wants zero codegen and only Android/iOS; it then needs hand-written migrations and `sqflite_common_ffi` for desktop tests |
| Repository/service layers exist? | **No** for persistence. `EmvcoRepository` is a parser. A new `data/` layer is needed: `AppDatabase` → DAOs → repositories (`ScanHistoryRepository`, `GeneratedQrRepository`, `DraftRepository`, `SigningKeyRepository`, `SettingsRepository`) registered as permanent GetX services in `InitialBinding` |
| Migrations required? | Schema v1 is greenfield. Future versions need migrations; adopt `validator_version` to re-validate scan rows after the CRC fix |
| Existing user data to migrate? | **Only key metadata.** On first DB open, back-fill `signing_key` from secure storage (`readAll()` and filter keys starting with `ed25519_private_` / `ed25519_public_`). Do **not** copy private PEMs. No other persisted data exists |
| Transactions | Draft save (header + all tag/subtag rows) atomically; "generate client QR" (insert `generated_qr` referencing `signing_key`); key creation spans **two stores** (secure storage + SQLite) and cannot be one transaction. Write the secure key first, then upsert metadata; reconcile on startup |
| Indexing | `created_at`/`scanned_at` DESC for history lists; `qr_kind`; partial index on favourites; unique `(institution_type_code, institution_id_code)`. Optional FTS5 table over `merchant_name`/payload if search is needed |
| Integrity | CHECK constraints (tag length, enums, CRC length); FK with `ON DELETE CASCADE` for draft children; `PRAGMA foreign_keys=ON`; store the payload exactly (no trimming/upper-casing after generation) |
| Backup / restore | Currently none. Recommend an explicit export/import (JSON or `.db` copy) for history/drafts. **Keys excluded by policy** (needs a product decision, Q-4). Decide whether the DB file should be included in Android Auto Backup (it would be by default unless excluded in `backup_rules.xml`) |
| Encryption | Scan/generated payloads contain **recipient names and PANs** (tag 26-03, 59), which is payment-sensitive data. Recommend **SQLCipher** (`sqlcipher_flutter_libs` with drift, or `sqflite_sqlcipher`), with the DB key generated randomly and stored in `flutter_secure_storage`; or at minimum mask PANs in denormalised columns and exclude the DB from cloud backup |
| Platform compatibility | Android: fine (minSdk from Flutter defaults). iOS: fine for SQLite, but the iOS app has other blockers (H-5). Desktop/web: SQLite is possible with drift, but the app currently fails at Firebase init. `sqlite3_flutter_libs` increases APK size by about 1–2 MB per ABI [Assumption based on typical builds] |

---

## 16. Security Findings

Each finding is classified as Critical, High, Medium, or Low. No secret values are reproduced in this report.

### Critical

**C-1. CRC-16 hex encoding drops leading zeros of the low byte, so about 5.5% of payloads get a wrong CRC.** **[Runtime-verified]**

- **Where:** `lib/shared/emvco/emvco_crc.dart:19-25` (`_toHex`), duplicated in `merchant_qr_controller.dart:245-251` and `client_qr_controller.dart:297-303`. Bytes come from `CRC.bigIntToUint8List` (`shared/crc/crc.dart:49-62`).
- **Cause:** each byte is converted with `toRadixString(16)` without `padLeft(2,'0')`, and only the final string is left-padded. Example: CRC `0x2C0C` becomes `"2C"+"C"` = `"2CC"`, which is padded to `"02CC"`.
- **Evidence:** an isolated Dart probe compared `EmvcoCrc.calculate` against a reference CRC-16/CCITT-FALSE (the catalogue check `"123456789"` → `29B1` matched). Then **110 of 2,000** realistic EMVCo payloads produced a different CRC. Example: reference `2C0C`, app `02CC`.
- **Impact:** (a) generated merchant/client/CRC-tool QR codes are rejected by compliant payment apps whenever the low CRC byte is below `0x10`; (b) **genuine third-party QR codes are displayed as "Invalid CRC"**. The tests do not catch this, because they compare the app against itself.

### High

**H-1. Non-ASCII payloads produce a wrong CRC.** **[Runtime-verified]** `EmvcoCrc.calculate` passes `qr.length` (UTF-16 code units) as the byte count of the UTF-8 buffer (`emvco_crc.dart:12-15`, same in both controllers), so CRC is computed over truncated bytes. A Bangla tag-64 payload gave reference `6BE8` and app `2225`. TLV lengths also use `String.length` (`merchant_qr_controller.dart:231`), which a spec decision must confirm (Q-2).

**H-2. Signature verification only works on the device that generated the keys.** `EmvcoQrValidationService` looks up the public key in **local** secure storage (`emvco_qr_validation_service.dart:202-226`). Any signed Client QR scanned on another device shows **"Invalid signature"** (`publicKeyNotFound` maps to `invalidSignature` in `displayStatus`). There is no import or distribution of trusted public keys.

**H-3. The signature covers only recipient name and PAN.** `buildSigningPayload` (`client_qr_signature_service.dart:22-29`). Amount (54), currency (53), MCC (52), country, city, institution codes, and point of initiation are **not signed**, so they can be altered without invalidating the signature. (Changing the institution changes which key is looked up, but an attacker who also controls that lookup is not prevented.)

**H-4. Keys are unrecoverable and unmanaged.** Keys are excluded from Android backup and device transfer (`res/xml/backup_rules.xml`, `data_extraction_rules.xml`), and there is no export, delete, rotate, or revoke (`emvco_private_key_storage_service.dart` has no such methods). Uninstalling or changing device permanently loses the institution's signing key. Also, **any user can create a key "for" any bank** (no authorisation; the key ID is just `type+id`).

**H-5. iOS build is missing mandatory configuration.** [Verified statically] `ios/Runner/Info.plist` has no `NSCameraUsageDescription` or `NSPhotoLibraryUsageDescription` (the camera/gallery will be refused or crash), no `GADApplicationIdentifier` (the Mobile Ads SDK requires it), and there is no `GoogleService-Info.plist` (so `Firebase.initializeApp()` at `main.dart:16` fails). [Not run]

### Medium

| ID | Finding | Location |
|---|---|---|
| M-1 | `Firebase.initializeApp()` and consent initialisation are awaited in `main()` with **no try/catch**. A Firebase init failure prevents the app from starting, even though core features do not need Firebase | `lib/main.dart:14-30` |
| M-2 | Client QR generation does not re-verify that the stored signature matches the *current* tag 59 / 26-03 values; the user can edit the name or PAN after signing and generate a QR with a stale (invalid) signature. Client QR also skips `EmvcoPaymentFields` validation. The PAN is upper-cased in the TLV (`client_qr_tag26_payment_network_state.dart:43-53`) but signed in its original case (mismatch if the PAN contains letters) | `client_qr_controller.dart:305-327, 450-531` |
| M-3 | The scanner marks content as EMVCo whenever the TLV parse does not throw (it never checks tag `00`='01'), so some non-EMVCo numeric strings can be shown as EMVCo field lists. The repository silently overwrites duplicate tags | `scan_controller.dart:252-259`, `emvco_repository.dart:30-50` |
| M-4 | Other QR: no input validation; the `mailto` query parameters are not URL-encoded; Wi-Fi, vCard, BizCard, calendar, FaceTime, geo, and URL emit raw text (no format), producing QR codes other scanners may not interpret | `other_qr_controller.dart:70-88` |
| M-5 | `android/app/google-services.json` is **tracked in git**. Firebase client config is not a secret by itself, but its API key should be restricted (package and SHA-1) in Google Cloud Console | `git ls-files` |
| M-6 | Release signing force-casts `key.properties` values (`as String`), so any build on a machine without `key.properties` fails at configuration time (even debug builds, because `signingConfigs.create("release")` is evaluated). The files are present locally and correctly git-ignored | `android/app/build.gradle.kts:43-50`, `android/.gitignore:12-14` |
| M-7 | GUID inconsistency: tag 26 uses `bd.org.bb.npsb`, while the signature templates use `bb.org.bb.npsp`. One is likely a typo; the validator enforces whichever is in code | `client_qr_tag26_payment_network_state.dart:4`, `client_qr_unreserved_signature_template_state.dart:4` |
| M-8 | Client **tag 27** is filled with Tag-62 "Additional Data" sub-fields (bill number, mobile, …), which is not the EMVCo structure for a merchant-account template (26–51) | `client_qr_additional_payment_network_dialog.dart:107-187` |
| M-9 | No authentication or authorisation for key generation or signing (by design today, but it matters if Client QR signatures are trusted downstream) | — |

### Low

| ID | Finding | Location |
|---|---|---|
| L-1 | AdMob App ID and banner unit IDs are hardcoded in source and asserted in a test (public identifiers, not credentials; centralise them per flavour) | `ad_service.dart:22-34`, `AndroidManifest.xml:37-39`, `test/ad_consent_and_qr_capacity_test.dart:84-98` |
| L-2 | Broad `catch (_)` swallowing with no logging hides failures (key generation, signing, share, consent) | multiple |
| L-3 | The debug "Disable Validation" global is correctly forced off in release (`emvco_generator_controller.dart:13-15`, menu gated by `kDebugMode`). It is still global mutable state | `app_constants.dart:5` |
| L-4 | Future SQL injection: the app has no SQL today. When integrating, **use parameterised queries / drift's typed API only**; scan payloads are untrusted, attacker-controlled input | — |
| L-5 | Tag 99 cannot be selected (`getRange(80, 99)` excludes index 99). A developer artefact filter `'AMAR NAM RAJIB'` remains in the dropdown code | `merchant_qr_view.dart:280-282,325`, `client_qr_view.dart:322-323,366` |
| L-6 | Sensitive data handling: recipient names and PANs live only in memory today (good). Persisting them introduces a new data-at-rest risk (§15 encryption) | — |
| L-7 | Scanned links are opened only for an allow-listed scheme set with `externalApplication` mode; Wi-Fi is never auto-applied. This is good practice and should be preserved | `scan_controller.dart:180-217` |

### Credential exposure check

- `android/key.properties` and `android/upload-keystore.jks` exist locally and are **git-ignored and not tracked** [Verified with `git check-ignore`/`git ls-files`].
- No passwords, tokens, or private keys were found in `lib/`. `ClientQrSignatureConfig` reads a seed from `--dart-define` (it is unused).

---

## 17. Technical Debt

| Category | Finding | Evidence | Recommendation |
|---|---|---|---|
| Duplicate code | Merchant and client controllers duplicate the 100-controller form, `createQrString`, `generateCrc`, `_toHex`, `applyLanguageTemplate`, `applyAdditionalFields`, tip/initiation logic | `merchant_qr_controller.dart` vs `client_qr_controller.dart` | Extract an `EmvcoPayloadBuilder` (pure Dart) plus a shared base controller; use `EmvcoCrc` everywhere |
| Duplicate code | Institution ID/type field widgets differ by **10 lines out of 216** after renaming; Tag-26 state classes are **identical**; sheet themes 495 vs 404 lines largely the same | `client_qr/widgets/*` vs `merchant_qr/widgets/*` | One shared widget set and one state class |
| Duplicate logic | Search logic is duplicated in `ScanController.searchList` and `KnowledgeBaseController.searchList` | | Shared helper |
| Unused files/functions | `emvco_key_generation_service.dart`, `client_qr_signature_config.dart`, `client_qr_signature_dialog.dart`, `glossy_button.dart`, `EMVCOSpecList.AddTag`, `FirebaseService.getDeviceToken`, `GenerateController` (empty), `CRC.ToHex/newSink/blockLengthInBytes`; 3 unused image assets | `rg` reference scan | Remove after confirmation |
| Large classes | `generate_keys_bottom_sheet.dart` (704 lines), `emvco_spec_list.dart` (677), `client_qr_tag26_sheet_theme.dart` (495), `client_qr_controller.dart` (486) | line counts | Split |
| Tight coupling | Controllers create their own dependencies; `shared/emvco/emvco_qr_validation_service.dart` imports from `features/client_qr` and `features/emvco_generator` (shared depends on features, an inverted dependency) | imports lines 5–8 | Move the signature/key abstractions into `shared/` or `domain/` |
| UI in state | `RxList<Widget>` in controllers | `merchant_qr_controller.dart:55-56` | Store a set of tag IDs; build widgets in the view |
| Missing abstractions | No repository interfaces, no storage abstraction, no domain model for a QR payload/form | | Introduce before SQLite |
| Naming | `emvFileds` (typo, lowercase class), PascalCase fields in `EMVSpec`/`EMVCOSpecList` (`Id`, `SpecList`, `GetSpecByIndex`), `crcHelper`, `crc_Helper.dart`, `crcParameters.dart`; UI typos "Pllease", "Dyanamic", "Loyality", "CALENDER", "PAYEMENT" | various | Rename during refactor (lints currently tolerate it) |
| Hardcoded business rules | MCC `4829`, GUIDs, institution list, signature payload composition, payment-field rules | cited above | Centralise in a config/constants module; consider DB for the institution list |
| Missing error handling | `extractLanguageTemplate`, `extractMerchantAccountTemplate`, `extractUnreservedTemplate` are not wrapped in try/catch (`scan_controller.dart:128-153`); `int.parse(o.Length)` would throw on `"NA"` specs (`MerchantAccountInfo`/`UnreservedTemplates` length "NA") if ever used for a form field | | Guard and parse safely |
| Loading/empty states | No empty state on the Scan tab before the first scan; no progress indicator during gallery analysis or signature generation; Knowledge Base search "no match" keeps the old list and shows a toast | | Add explicit states |
| Performance | `EMVCOSpecList` is rebuilt per `EmvcoRepository` instance (≥ 4 copies of ~500 `EMVSpec`s); CRC uses `BigInt` per byte and builds the table on every call; the search filter recomputes `_filteredItems` twice per build in pickers | `emvco_repository.dart:6`, `crc.dart` | Singleton spec; int-based CRC |
| Dormant bug | The `CRC.ComputeCrc` RefOut branch skips the last byte (`< (offset+length)-1`); unused by CCITT-FALSE | `crc.dart:68` | Replace the engine with a small int implementation |
| Inconsistent DI | Bindings plus `Get.put` in `build` for the same controller | `emvco_generator_view.dart:19`, `other_qr_view.dart:20` | Use bindings only |
| Deprecated API | `ButtonBar` (deprecated in recent Flutter), `Radio.groupValue` | `scan_view.dart:29`, `generate_view.dart:26`, `qr_image_view.dart:82` | Migrate (`OverflowBar`, `RadioGroup`) |
| Docs | README is the default template | `README.md` | Document architecture and run instructions |

---

## 18. Testing Assessment

> **The test suite was not executed during this audit** (to avoid writing build artifacts). The only runtime verification performed was the isolated CRC probe described in C-1, which ran from the system temp folder and was deleted afterwards.

### 18.1 Existing tests (11 files, `test/`)

| File | Type | Covers |
|---|---|---|
| `emvco_crc_generator_test.dart` | Unit | CRC tool input rules; CRC length and casing; **self-consistency only** |
| `emvco_qr_validation_service_test.dart` | Unit | TLV CRC split; invalid CRC precedence; incomplete vs valid payment; single-tag signature; bad signature length; signature split |
| `client_qr_signature_service_test.dart` | Unit | Signing payload normalisation; 64-byte / 88-char signature; split |
| `emvco_private_key_storage_service_test.dart` | Unit | Key ID/storage-key naming; PKCS#8/SPKI PEM round trips (no secure-storage mock) |
| `merchant_qr_generation_test.dart` | Unit (controller) | Required-field validation; dynamic QR requires amount; CRC appended (self-consistent) |
| `merchant_account_template_test.dart` | Unit (repo/controller) | Template spec naming for 26–51 vs 80–99; scan extract routing |
| `ad_consent_and_qr_capacity_test.dart` | Unit/widget | Ad slot lifecycle with consent; ad ID constants; QR capacity at ECC H |
| `qr_image_layout_test.dart` | Widget | QR sizing on 360dp; ECC H; logo ratio |
| `accessibility_text_scale_test.dart` | Widget | Share button presence; validation panel label |
| `qr_share_cache_test.dart` | Unit (I/O) | Temp folder path; file deletion |
| `widget_test.dart` | Widget smoke | App renders the "AttoQR" title |

### 18.2 Coverage assessment (static)

| Area | Coverage |
|---|---|
| Unit: EMVCo domain (TLV, validation, signature, PEM) | Good breadth, but **no known-answer CRC vectors** (C-1 escaped because of this) |
| Unit: controllers | Merchant only (partial). None for client, scan flows, CRC controller, other QR |
| Widget | Smoke tests, QR image layout, validation panel. No form interaction tests |
| Integration (`integration_test/`) | **Absent** |
| Business logic | Payment field rules partially covered; client signature end-to-end (sign → QR → scan → verify) **not covered** |
| Infrastructure | No CI config found in the repo; no coverage reports |

### 18.3 Missing critical test scenarios

1. CRC known-answer tests (the `"123456789"` → `29B1` check plus EMVCo sample payloads with low-byte < `0x10`) and non-ASCII payloads.
2. End-to-end Client QR: generate keys (mocked secure storage) → sign → build → validate = valid; tamper amount → still valid (documents H-3); other-device → `publicKeyNotFound`.
3. Repository parse of malformed/odd-length/duplicate-tag payloads.
4. Other QR formatting per type, including URL-encoding.
5. Scan flow: camera cancel; non-EMVCo text; gallery without barcode.
6. Future SQLite: migration tests (drift schema dumps), DAO CRUD, transaction rollback, key-metadata back-fill.

---

## 19. Recommended Implementation Roadmap

> [Recommendation] Ordered to minimise risk. Each phase should keep current behaviour intact behind tests.

| Phase | Goal | Key tasks | Exit criteria |
|---|---|---|---|
| **0. Stabilise correctness** | Avoid persisting wrong data | Fix `_toHex` byte padding and UTF-8 byte length in **one** CRC routine; make the merchant/client controllers call `EmvcoCrc`; add known-answer tests; resolve the GUID question (Q-1) | CRC matches the reference for 100% of the probe set; tests green |
| **1. Prepare the domain** | Decouple form state from widgets | Introduce `QrDraft` (pure Dart) and `EmvcoPayloadBuilder`; replace `RxList<Widget>` with a tag-ID set; add `toMap/fromMap` to sub-template states; pass a structured argument (`kind`, `payload`, optional `draftId`, `keyId`) to `/GenerateQrImage` | Controllers build payloads via the builder; existing tests green |
| **2. Data layer scaffold** | Add SQLite without features | Add drift + `sqlite3_flutter_libs` (+ SQLCipher decision); `AppDatabase` v1 schema (§14); DAOs; repositories; register in `InitialBinding` as permanent services; guard startup (do not block `runApp`) | In-memory DB unit tests for every DAO |
| **3. Key inventory** | Persist key metadata | Upsert `signing_key` after secure-storage writes; back-fill from secure storage on first run; Key list screen; delete/revoke flow (secure storage + row) | Keys listed after restart; no private PEM in DB |
| **4. Generated history** | Persist outputs | Insert on QR Image open; History screen (list, search, favourite, re-open, share, delete) | Payload survives restart |
| **5. Scan history** | Persist scans | Insert after validation; History tab; re-validate rows with an old `validator_version` | Results survive restart |
| **6. Drafts and templates** | Persist forms | Save/load/rename/delete drafts for Merchant/Client; autosave on route pop | Form restored after leaving and re-entering |
| **7. Settings** | Persist preferences | `app_setting` for Show Validation (and future options) | Toggle survives restart |
| **8. Backup and portability** | Avoid data loss | Export/import history and drafts; decide on key export and public-key import (addresses H-2/H-4); update `backup_rules.xml` for the DB file per decision | Documented and tested restore |
| **9. Hardening** | Production readiness | Wrap Firebase/consent init; iOS plist/config; remove dead code and unused deps; integration tests | Release checklist passes |

---

## 20. Risks and Unresolved Questions

### 20.1 Risks

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Persisting payloads generated with the defective CRC | High if Phase 0 is skipped | High | Fix CRC first; store `validator_version` |
| Two-store inconsistency (secure storage vs SQLite) for keys | Medium | Medium | Secure storage is the source of truth; reconcile on startup |
| Storing PAN/name at rest | Certain once persisted | High (compliance) | SQLCipher, masking, backup exclusion, retention policy |
| Large uncommitted working tree (72 modified/deleted/untracked entries before this audit, including `pubspec.yaml`, `pubspec.lock`, most controllers; deletion of `rabbitmq_service.dart` and `MIGRATION_REPORT.md`) | Present now | High (loss or merge conflicts) | **Commit or branch the current state before starting SQLite work** |
| GetX route-scoped controller disposal discarding unsaved drafts | High | Medium | Autosave drafts in `onClose` |
| Build fails without `key.properties` | Certain on other machines/CI | Medium | Make release signing conditional |
| Startup blocked by consent timeouts when offline | Medium | Low/Medium | Initialise consent after `runApp` |

### 20.2 Unresolved questions (need product or domain owner input)

| ID | Question |
|---|---|
| Q-1 | Which GUIDs are correct for NPSB: `bd.org.bb.npsb` (tag 26) and/or `bb.org.bb.npsp` (tags 80/81)? |
| Q-2 | Should TLV lengths count characters or UTF-8 bytes for non-ASCII tag 64 content in the Bangladesh QR spec? |
| Q-3 | Is the 5-bank institution list final, or must users or admins add institutions (which justifies an `institution` table)? |
| Q-4 | Should signing keys be exportable or backup-able, and how should verifiers obtain other institutions' public keys (file/QR import, or a server)? |
| Q-5 | Should the signature cover additional fields (amount, currency, MCC, institution)? This would change the signed-payload contract and break compatibility with already-issued QR codes. |
| Q-6 | Is iOS (or desktop/web) in scope for the SQLite release? |
| Q-7 | Retention policy for scan and generated history (count/time limits, user deletion)? |
| Q-8 | Should history be encrypted (SQLCipher) given that PANs are stored? |
| Q-9 | What is the intended structure of Client QR tag 27 (currently Tag-62-style fields)? |
| Q-10 | Was the removal of the RabbitMQ integration intentional and final? |

---

## 21. Final Audit Conclusion

AttoQR is a focused, **offline-capable EMVCo QR toolkit** built with a feature-first GetX structure. Its EMVCo parsing, validation, and signing logic is reasonably well isolated in `lib/shared/emvco` and the client signature and key services, and that logic has meaningful unit tests. The app has **no backend**: network use is limited to AdMob/UMP and Firebase push, so a **local SQLite database fits the architecture naturally**, and there is almost no legacy data to migrate.

The main obstacles are structural and correctness-related, not technological:

1. **The CRC routine is wrong for a measurable share of payloads (runtime-verified).** Fix it before any data is persisted.
2. Form state is tied to UI objects (`TextEditingController` arrays, `RxList<Widget>`), so a pure data model must be introduced to persist drafts.
3. There is no persistence or repository layer; one must be added (drift recommended) and wired through GetX bindings.
4. Key management needs a product decision on backup, export, and public-key distribution. Without it, signed Client QR codes cannot be verified across devices.

With Phase 0–2 of the roadmap completed, SQLite integration for history, drafts, key inventory, and settings is **feasible with low risk to existing functionality**.

*No existing source code, configuration, dependencies, or application functionality was modified during this audit. This report file is the only addition to the repository.*
