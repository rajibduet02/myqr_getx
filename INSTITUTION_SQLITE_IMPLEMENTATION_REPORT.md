# AttoQR — Local SQLite Institution Management: Implementation Report

Date: 2026-12-03
Toolchain used for verification: Flutter 3.44.6 (stable), Dart 3.12.2, Windows host.
Physical-device testing: **not performed**. All results below come from `flutter analyze` and `flutter test` on the host.

---

## 1. Executive summary

Institution Management is implemented with a local SQLite database (`attoqr.db`).

- A new **Add Institution** item sits directly below **Generate CRC** in the EMVCo Generator overflow menu.
- It opens a bottom sheet with exactly two fields, **Institution Code** and **Institution Name**, plus **Save Institution** and **Cancel**.
- Institutions are stored in a single `institutions` table. On first creation it is seeded with the five existing institutions.
- The **Merchant QR → Tag 26 → 02 Acquirer Institution ID → Select Institution** picker now reads from SQLite and refreshes every time it opens.
- Newly added institutions can be searched and selected immediately. The selected code is written to Tag 26 subtag 02 exactly as before.
- Client QR and Generate Keys still use the hard-coded list, as required.
- No cryptographic, key-storage, or trust behavior was changed.

Verification:
- `flutter analyze` reports 0 errors, 0 warnings, and 160 infos, identical to the baseline. None of the infos are in new or modified feature files.
- `flutter test` passes 77/77: the 46 baseline tests, 15 new database tests, and 16 new UI/controller tests.

## 2. Existing implementation locations

| Concern | Location |
|---|---|
| EMVCo Generator overflow menu | `lib/features/emvco_generator/view/emvco_generator_view.dart` (`PopupMenuButton<String>`) |
| Generate Keys sheet (style reference) | `lib/features/emvco_generator/view/generate_keys_bottom_sheet.dart` |
| Generate CRC screen | Route `AppRoutes.generateCrc` (`/GenerateCRC`) |
| Shared institution model + hard-coded list | `lib/shared/models/recipient_institution_ids.dart` |
| Merchant Tag 26 institution wrapper | `lib/features/merchant_qr/models/merchant_qr_tag26_institution_ids.dart` |
| Merchant Tag 26 institution field + picker | `lib/features/merchant_qr/widgets/merchant_qr_tag26_institution_id_field.dart` |
| Merchant Tag 26 APN sheet | `lib/features/merchant_qr/view/merchant_qr_tag26_additional_payment_network_bottom_sheet.dart` |
| Tag 26 TLV encoding | `lib/features/merchant_qr/models/merchant_qr_tag26_payment_network_state.dart` (`buildEncodedValue`) |
| App-level GetX registration | `lib/features/home/binding/home_binding.dart` (`InitialBinding`, used by `main.dart`) |
| Toast style | `Fluttertoast.showToast(gravity: CENTER, backgroundColor: AppColors.primary, textColor: white, fontSize: 16)` |

## 3. Exact files, classes, and functions identified before implementation

- `RecipientInstitutionId` (`code`, `name`, `displayText`, `matchesQuery`) and `RecipientInstitutionIds.all` / `findByCode` in `recipient_institution_ids.dart`.
- `typedef MerchantQrTag26InstitutionId = RecipientInstitutionId` and `MerchantQrTag26InstitutionIds.all` / `findByCode`, which delegate to the shared list.
- `MerchantQrTag26InstitutionIdField` (`selectedCode`, `onSelected`, `build`, `_openPicker`), `_MerchantQrTag26InstitutionIdPickerSheet(State)` (`_searchController`, `_filteredItems`), and `_MerchantInstitutionPickerRow`.
- `EmvcoGeneratorView.build`, including the `PopupMenuButton.onSelected` / `itemBuilder` for `generate_keys` and `generate_crc`, plus the debug-only Disable Validation item.
- `showGenerateKeysBottomSheet` / `_GenerateKeysBottomSheetState`, which use `ClientQrTag26SheetTheme`, `ClientQrTag26SheetHandle`, and `ClientQrBottomSheetHeader`.
- `InitialBinding.dependencies()`.
- `MerchantQrTag26PaymentNetworkState.selectedRecipientsInstitutionIdCode` and `buildEncodedValue()`.

## 4. Existing institution list consumers

| Consumer | Source after this change |
|---|---|
| Merchant QR Tag 26 field/picker | **SQLite** (via `InstitutionController`); falls back to the static list if no controller is registered or the loaded list is empty |
| Client QR Tag 26 field/picker (`client_qr_tag26_institution_ids.dart`, `client_qr_tag26_institution_id_field.dart`) | Unchanged: static list |
| Generate Keys (`generate_keys_bottom_sheet.dart`, `RecipientInstitutionIds.all`) | Unchanged: static list |

`RecipientInstitutionIds` and `MerchantQrTag26InstitutionIds` are kept unchanged. They serve as the seed source and the offline fallback.

## 5. SQLite dependency versions

Added with `flutter pub add sqflite path dev:sqflite_common_ffi`:

| Package | Constraint | Resolved | Kind |
|---|---|---|---|
| `sqflite` | `^2.4.6` | 2.4.6 | direct main |
| `path` | `^1.9.1` | 1.9.1 | direct main (was already transitive) |
| `sqflite_common_ffi` | `^2.4.7` | 2.4.7 | direct dev (tests only) |

New transitive packages: `sqflite_android` 2.4.6, `sqflite_darwin` 2.4.6, `sqflite_common` 2.5.17, `sqflite_platform_interface` 2.4.4, `synchronized` 3.6.1+1, `sqlite3` 3.5.2, `native_toolchain_c` 0.19.2, `glob` 2.2.0.

Compared with the pre-change `pubspec.lock`, no existing package changed version. The only edit to an existing entry is `path` moving from transitive to direct main. Flutter also regenerated `macos/Flutter/GeneratedPluginRegistrant.swift` (+2 lines registering `sqflite_darwin`).

**Note:** the `sdks` floor in `pubspec.lock` rose from Dart `>=3.10.7` / Flutter `>=3.38.4` to Dart `>=3.12.0` / Flutter `>=3.44.0`. The current `sqflite` family (and `synchronized`) requires that floor. Older `sqflite` releases still resolve to the same newer transitive packages, so avoiding it would need `dependency_overrides`, which was not done. See section 21.

## 6. Database name and local storage strategy

- File name `attoqr.db`. Path is `join(await databaseFactory.getDatabasesPath(), 'attoqr.db')`, the platform's standard app-private database directory.
- Schema version 1, using `openDatabase(version: 1, onCreate: ...)`. The schema and seed rows are created only when the file does not exist; the database is never recreated on launch.
- `AppDatabase` is a single app-wide instance, registered permanently with GetX. It memoizes the opening future so concurrent callers share one connection. A failed open is not cached, so later calls can retry.
- The database is opened lazily, the first time `InstitutionController.onInit` refreshes. Startup does not wait for it, and a failure never blocks app launch.
- Fully offline: no network or backend is involved.
- Only institution code and name are stored. No private keys, public keys, or secrets are written to SQLite; signing keys remain in `flutter_secure_storage`.
- All queries use `query`/`insert` with `where` + `whereArgs` (parameterized). The only raw SQL is the static `CREATE TABLE` statement.

## 7. Database schema

Created exactly as specified (`AppDatabase.createInstitutionsTableSql`):

```sql
CREATE TABLE institutions (
    code TEXT NOT NULL PRIMARY KEY,
    name TEXT NOT NULL
        CHECK (length(trim(name)) > 0),
    CHECK (
        length(code) = 4
        AND code NOT GLOB '*[^0-9]*'
    )
);
```

No other tables were created.

## 8. Default institution seed records

Inserted in the same transaction as `CREATE TABLE`; sqflite runs `onCreate` inside a transaction. The rows come from `RecipientInstitutionIds.all`:

| code | name |
|---|---|
| 0060 | BRAC Bank PLC |
| 0085 | Dhaka Bank PLC |
| 0095 | Eastern Bank PLC |
| 0170 | Prime Bank PLC |
| 0275 | Meghna Bank PLC |

Seeds are never inserted again on later launches. A test verifies that reopening keeps exactly one copy of each seed and preserves user rows.

## 9. New files created

| File | Lines | Purpose |
|---|---|---|
| `lib/core/database/app_database.dart` | 85 | `AppDatabase`: open/memoize, schema, seed, `close()`. Accepts an injectable `DatabaseFactory`/`path` for tests. |
| `lib/shared/repositories/institution_repository.dart` | 116 | `InstitutionRepository` (`getAllInstitutions`, `findByCode`, `institutionExists`, `addInstitution`, `isValidCode`) plus typed exceptions |
| `lib/features/institution_management/controller/institution_controller.dart` | 97 | `InstitutionController` (reactive list, refresh, add, validation) and `InstitutionMessages` |
| `lib/features/institution_management/view/add_institution_bottom_sheet.dart` | 264 | `showAddInstitutionBottomSheet`, `AddInstitutionBottomSheet` |
| `test/institution_database_test.dart` | 190 | 15 SQLite tests using an FFI adapter and a temp directory |
| `test/institution_management_ui_test.dart` | 459 | 16 widget/controller tests using a fake repository |
| `INSTITUTION_SQLITE_IMPLEMENTATION_REPORT.md` | — | This report |

## 10. Existing files modified

| File | Change |
|---|---|
| `lib/features/emvco_generator/view/emvco_generator_view.dart` | One import, one `PopupMenuItem` (`add_institution`) after Generate CRC, and one `onSelected` branch |
| `lib/features/home/binding/home_binding.dart` | Three imports and three guarded `Get.put(..., permanent: true)` registrations in `InitialBinding` |
| `lib/features/merchant_qr/widgets/merchant_qr_tag26_institution_id_field.dart` | Data source switched to `InstitutionController`, wrapped in `Obx`, with a static-list fallback and refresh on picker open. Layout, widgets, text, and callbacks unchanged. |
| `pubspec.yaml` / `pubspec.lock` | Dependencies from section 5 |
| `macos/Flutter/GeneratedPluginRegistrant.swift` | Auto-regenerated by Flutter for `sqflite_darwin` |

All other entries in `git status` / `git diff --stat` were uncommitted changes that existed before this work. They were not touched; nothing was committed, stashed, reset, or discarded.

## 11. GetX dependency registration

In `InitialBinding.dependencies()` (run once from `GetMaterialApp.initialBinding` in `main.dart`), after the existing Ad/Firebase registrations:

```dart
if (!Get.isRegistered<AppDatabase>()) Get.put<AppDatabase>(AppDatabase(), permanent: true);
if (!Get.isRegistered<InstitutionRepository>()) Get.put(InstitutionRepository(Get.find<AppDatabase>()), permanent: true);
if (!Get.isRegistered<InstitutionController>()) Get.put(InstitutionController(Get.find<InstitutionRepository>()), permanent: true);
```

- One database, one repository, and one controller for the app's lifetime. The `isRegistered` guards prevent duplicates.
- No database connection is created in a `build` method.
- Widgets look up the controller through `Get.isRegistered`/`Get.find` and react through `Obx` on `institutions` (an `RxList`) and `loadError` (an `RxnString`).

## 12. Add Institution menu implementation

Resulting menu order: (debug-only Disable Validation), **Generate Keys**, **Generate CRC**, **Add Institution**.

- The new item uses the same `PopupMenuItem<String>` / `Text(..., style: AppStyles.normalText)` styling, with no icon.
- Selecting it calls `showAddInstitutionBottomSheet(context)`.
- The Generate Keys and Generate CRC handlers are unchanged; tests confirm both still work.

## 13. Add Institution bottom sheet implementation

- Built from the same components and tokens as the Generate Keys sheet: `ClientQrTag26SheetHandle`, `ClientQrBottomSheetHeader(title: 'Add Institution', onClose)`, `ClientQrTag26SheetTheme` field decoration, label style, spacing, button height and radius, the `AppStyles.primaryButtonStyle` primary button, and the `charcoalLight` **Cancel** text button.
- **Institution Code** field:
  - Placeholder "Enter institution code".
  - `TextInputType.number`, `maxLength: 4` (counter hidden).
  - `FilteringTextInputFormatter.digitsOnly` plus `LengthLimitingTextInputFormatter(4)`.
  - Stored as `TEXT`, so leading zeros are preserved.
- **Institution Name** field: placeholder "Enter institution name", Unicode allowed, no capitalization or case conversion.
- Keyboard handling: wrapped in `Padding(bottom: viewInsets.bottom)` inside a `SingleChildScrollView` with `isScrollControlled: true`.
- Both `TextEditingController`s are disposed.
- Double submit is prevented by an `_isSaving` guard. While saving, the button is disabled and shows a spinner, the fields and Cancel/close are disabled, and `PopScope(canPop: false)` blocks dismissal.
- On failure, the sheet stays open and the entered values are kept.
- On success:
  - The row is inserted and the controller list refreshed.
  - The sheet closes and the toast "Institution added successfully." appears.
  - The user stays on the EMVCo Generator. Merchant and Client form state and the current tab are untouched; a test confirms this.
- Toasts use the existing style (center, `AppColors.primary` background, white text, size 16).

## 14. Merchant QR institution picker integration

`MerchantQrTag26InstitutionIdField`:

- **Field label:** inside `Obx`, resolves the selected code with `controller.findLoadedByCode(code)`, falling back to `MerchantQrTag26InstitutionIds.findByCode(code)`. When the picker is reopened, a newly added institution's name is shown.
- **Picker list:** `initState` calls `controller.refreshInstitutions()`, so the list is re-read from SQLite on every open. The list is built inside `Obx` from `controller.institutions`. It falls back to the static list if the loaded list is empty, for example when storage failed.
- **Storage failure:** if loading failed, a small "Unable to load institutions. Please try again." line appears under the search field. The rest of the app is unaffected.
- **Unchanged:** sheet height (62%), handle, title "Select Institution", search field ("Search institution..."), divider, row widget with code badge, check icon, typography, and the selection callback (`onSelected(code)` then `Navigator.pop`).
- `findLoadedByCode` always reads the reactive list before returning, so `Obx` subscribes even when nothing is selected. Without this, GetX throws "improper use of GetX" when the field is empty; tests caught this during development.

## 15. Institution search behavior

Reuses `RecipientInstitutionId.matchesQuery` unchanged:

- Trims the query; an empty query shows everything.
- Matches when the code contains the query, or when the name or `"code - name"` contains it case-insensitively.
- Results stay ordered by code ascending, as returned by `ORDER BY code ASC`.

Tests cover search by code (`0085`), by lowercase partial name (`sample micro`), and by uppercase name (`BRAC`).

## 16. Tag 26 selection and encoding compatibility

- Selection still calls the existing callback, which sets `state.selectedRecipientsInstitutionIdCode = code` in the unchanged APN sheet.
- Encoding is unchanged: `MerchantQrTag26PaymentNetworkState.buildEncodedValue()` writes subtag 02 as `02` + length + code. A new institution `0123` therefore encodes as `02040123`, keeping its leading zero.
- A test checks the full value: GUID `bd.org.bb.npsb`, type `01`, ID `0123`, PAN `1234567890` encodes to `0014bd.org.bb.npsb0102010204012303101234567890`.
- EMVCo IDs, NPSB GUIDs, and CRC logic were not touched.

## 17. Validation rules

The UI and controller check in this order; the first failure wins:

| Condition | Message |
|---|---|
| Code empty | Please enter institution code. |
| Code not exactly 4 ASCII digits (`^[0-9]{4}$`) | Institution code must contain exactly 4 digits. |
| Name empty or whitespace-only after trim | Please enter institution name. |
| Code already exists (SQLite PRIMARY KEY unique violation) | An institution with this code already exists. |
| Any other storage error | Unable to save institution. Please try again. |

- **Repository:** independently validates the code and the trimmed name, trims the name before inserting, and inserts with `ConflictAlgorithm.abort` (never `replace`). It maps unique-constraint errors to `DuplicateInstitutionCodeException` and every other database error to `InstitutionStorageException`. Raw SQL errors are never shown to users.
- **Schema:** the CHECK constraints are a second line of defense. A test confirms invalid rows are rejected even when inserted directly.
- **Trust boundary:** adding an institution only creates a local reference row. It is not added to Generate Keys, Client QR, trusted-institution verification, or NPSB registration, and no cryptographic trust is established.

## 18. Automated test results

`flutter test`: **77 passed, 0 failed** (baseline 46 passed).

`test/institution_database_test.dart` (15). Each test uses `sqflite_common_ffi` with `databaseFactoryFfi` and a fresh `Directory.systemTemp.createTemp(...)` path, deleted in tearDown. The real user database is never touched.
- Isolated temp path.
- Schema: table, columns, types, NOT NULL, PK, version 1.
- Seed contents and order.
- Valid insert with trimmed name.
- Unicode name with case preserved.
- Duplicate rejected and original kept.
- Invalid codes rejected (`''`, `123`, `12345`, `12a4`, `' 123'`, full-width digits, `12.4`).
- Empty and whitespace names rejected.
- Schema CHECK constraints on direct inserts.
- Leading zeros preserved.
- `findByCode` returns null for unknown codes.
- Ordering by code ascending.
- Persistence after close/reopen with no duplicate seeds.
- Concurrent first access shares one connection.
- Storage failure is wrapped as `InstitutionStorageException`.

`test/institution_management_ui_test.dart` (16). Uses a fake `InstitutionRepository` and a mocked Fluttertoast channel that records messages.
- Menu: order Generate Keys → Generate CRC → Add Institution; Generate Keys sheet still opens; Generate CRC still navigates to `/GenerateCRC`; Add Institution sheet fields, placeholders, keyboard type, and maxLength.
- Sheet:
  - Validation order and messages.
  - Code formatter keeps digits only, at most 4.
  - Successful save closes the sheet, shows the toast, and refreshes the list.
  - Duplicate keeps the sheet open with values.
  - Storage failure shows the generic message and keeps values.
  - Double-submit prevention.
  - Merchant form fields and selected tab are preserved.
- Picker:
  - A new institution is listed and selectable, and the Tag 26 payload uses its code.
  - Storage is re-read on every open.
  - Search by code and case-insensitive name.
  - Reopening resolves the stored name.
  - Falls back to the built-in list with an error line when storage fails.

Test note: the EMVCo Generator view tests ignore `RenderFlex overflowed` reports only. Under the test font, two existing fixed-width rows overflow: the Merchant "Generate" button row (`merchant_qr_view.dart:90`) and the debug-only "Disable Validation" menu row. They were left as is because changing those screens was out of scope. All other errors still fail the tests.

The existing `test/widget_test.dart` app smoke test still passes. In that environment SQLite has no platform plugin; the controller catches the failure and the app starts normally, which confirms that a database failure does not block launch.

## 19. Analyzer results

`flutter analyze`: **0 errors, 0 warnings, 160 infos**. This is identical to the baseline (0 / 0 / 160). No analyzer issues are reported in any new file or in the three modified source files. Existing infos elsewhere were left untouched, as instructed. (`flutter analyze` exits with code 1 because of the existing infos, both before and after.)

Other checks:
- `flutter pub get` succeeds.
- `git diff --check` reports no whitespace errors, only Git's informational LF→CRLF notices for files that were already modified.

## 20. Existing functionality preserved

- Merchant QR layout, the APN sheet, picker visuals, and the selection callback are unchanged.
- Client QR still uses the static list; no Client files were modified.
- The Generate Keys sheet, Ed25519 key generation, `flutter_secure_storage` usage, and key IDs are unchanged.
- The Generate CRC route and CRC code are unchanged. The pre-existing CRC defect reported in `PROJECT_AUDIT_REPORT.md` was intentionally not fixed here.
- Payload generation, scanning, image/share, AdMob, Firebase, consent, notifications, branding, and theme are unchanged.
- The institution type list, EMVCo IDs, and NPSB GUIDs are unchanged.
- No public interface was removed; `RecipientInstitutionIds` and `MerchantQrTag26InstitutionIds` remain.
- No edit/delete of institutions and no other tables were added, per scope.
- Drift, Hive, and SharedPreferences were not used.
- All pre-existing working-tree changes are preserved; no commit, push, stash, reset, or discard was performed.

## 21. Remaining risks or limitations

- **SDK floor raised:** the resolved `sqflite` packages require Dart ≥ 3.12 / Flutter ≥ 3.44, recorded in `pubspec.lock`. Machines or CI on older Flutter versions must upgrade, or the team must pin older `sqflite_*` and `synchronized` versions with `dependency_overrides`. `pubspec.yaml`'s `environment.sdk: ^3.10.7` was left unchanged.
- **Not tested on a device:** behavior on real Android/iOS hardware has not been verified (see section 22). The SQLite logic was tested on the host through the FFI adapter, which uses the same SQL engine but not the mobile plugin channel.
- **Fallback list on failure:** if storage fails, the Merchant picker shows the five built-in institutions plus an error line. User-added institutions are unavailable until storage recovers.
- **No edit/delete:** an institution added with a wrong name cannot be corrected in the app, because editing and deleting were out of scope.
- **Scope of SQLite data:** user-added institutions appear only in the Merchant QR picker. Client QR and Generate Keys intentionally do not see them.
- **Schema migrations:** none exist yet (version 1). A future `onUpgrade` will be needed for any schema change.
- **Pre-existing issues:** the CRC defect and the two test-font layout overflows remain untouched.

## 22. Manual device testing instructions

Run `flutter run` on an Android or iOS device or emulator, then:

1. Open **EMVCo Generator** and tap the overflow (⋮) menu. Confirm the order is Generate Keys, Generate CRC, Add Institution (Disable Validation appears first in debug builds).
2. Confirm Generate Keys still opens its sheet and Generate CRC still opens its screen.
3. Tap **Add Institution**. Confirm the title, the two fields with their placeholders, the numeric keyboard for the code, and that the sheet scrolls above the keyboard.
4. Validation:
   - Leave the code empty and tap Save: "Please enter institution code."
   - Enter `12`: "Institution code must contain exactly 4 digits."
   - Try typing letters or a 5th digit; they should be blocked.
   - Enter a valid code with a blank name: "Please enter institution name."
5. Enter `0060` with any name: "An institution with this code already exists." The sheet should stay open with the values kept.
6. Enter `0123` and `Test Bank` and tap Save. The sheet should close with "Institution added successfully.", and you should remain on the same tab with Merchant form contents unchanged.
7. Go to **Merchant QR → 26 (Additional Payment Network) → 02 Acquirer Institution ID → Select Institution**. Confirm the five original banks plus `0123 Test Bank`, in code order.
8. Search `test`, `TEST`, and `0123`; each should find the new row. Select it and confirm the field shows `Test Bank` / `0123` and the picker closes.
9. Save the APN sheet, generate the QR, and scan or decode it. Confirm Tag 26 contains `02040123`.
10. Force-close and relaunch the app. Repeat step 7 and confirm `0123 Test Bank` is still present and the seeds are not duplicated.
11. Enable airplane mode and repeat steps 6–8 with a new code to confirm the feature works offline.
12. Open **Client QR** Tag 26 and **Generate Keys**. Confirm they still show only the five built-in institutions.
