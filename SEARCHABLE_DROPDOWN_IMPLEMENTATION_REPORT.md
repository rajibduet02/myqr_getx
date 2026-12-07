# AttoQR — Application-Wide Dropdown Search: Implementation Report

Date: 2026-12-07
Toolchain: Flutter 3.44.6 (stable), Dart 3.12.2, Windows host.
Physical-device testing: **not performed**. Results come from `flutter analyze` and `flutter test` on the host.

---

## 1. Executive summary

- **Inventory:** 14 item-selection components in `lib/`. Six already had search: all of them bottom-sheet institution pickers. Eight did not.
- **Result:** all eight now have search.
  - **Five `AppDropdown` menus** (Merchant 02–51, Merchant 80–99, Client 02–51, Client 80–99, Other QR type) get search through one opt-in, backward-compatible change to the shared `AppDropdown`.
  - **Three Merchant Channel option pickers** (Media, Transaction Location, Merchant Presence) get the same search field the institution pickers already use.
- **Behavior:**
  - Matching is real-time, trimmed, case-insensitive and partial, on both code and name.
  - The source list is never modified, and selection passes the original value to the existing callback.
- **Unchanged:** the six searchable pickers, SQLite, and all business logic.

Verification:
- `flutter analyze`: 0 errors, 0 warnings, 160 infos. Same as the baseline; none are in new code.
- `flutter test`: 97/97 passing, against a baseline of 77/77. The 20 new tests are in `test/searchable_dropdown_test.dart`.

## 2. Existing search implementation discovered

Six bottom-sheet pickers share one pattern:

| Picker | File | Classes |
|---|---|---|
| Merchant Tag 26 Institution Type | `lib/features/merchant_qr/widgets/merchant_qr_tag26_institution_type_field.dart` | `MerchantQrTag26InstitutionTypeField`, `_MerchantQrTag26InstitutionTypePickerSheet(State)`, `_MerchantTypePickerRow` |
| Merchant Tag 26 Acquirer Institution ID (SQLite) | `lib/features/merchant_qr/widgets/merchant_qr_tag26_institution_id_field.dart` | `MerchantQrTag26InstitutionIdField`, `_MerchantQrTag26InstitutionIdPickerSheet(State)`, `_MerchantInstitutionPickerRow` |
| Client Tag 26 Institution Type | `lib/features/client_qr/widgets/client_qr_tag26_institution_type_field.dart` | `ClientQrTag26InstitutionTypeField`, `_ClientQrTag26InstitutionTypePickerSheet(State)`, `_PickerRow` |
| Client Tag 26 Recipient Institution ID | `lib/features/client_qr/widgets/client_qr_tag26_institution_id_field.dart` | `ClientQrTag26InstitutionIdField`, `_ClientQrTag26InstitutionIdPickerSheet(State)`, `_InstitutionPickerRow` |
| Generate Keys Institution Type | `lib/features/emvco_generator/view/generate_keys_bottom_sheet.dart` | `_InstitutionTypeSelector`, `_InstitutionTypePickerSheet(State)`, `_PickerRow` |
| Generate Keys Institution ID | same file | `_InstitutionIdSelector`, `_InstitutionIdPickerSheet(State)`, `_PickerRow` |

Shared characteristics:

- **Search input:**
  - Uses `Container(decoration: *SheetTheme.fieldDecoration())` around a `TextField`. The decoration has fill `#F7F8FA`, a 1px `#E3E6EA` border and radius 14.
  - The input decoration comes from `*SheetTheme.inputDecoration(hintText, prefixIcon: Icon(Icons.search_rounded, color: primary α0.75))`, with no borders, content padding 16/16, and hint color `#9AA3AD`.
  - Text style is `AppStyles.formTextStyle` with `cursorColor: AppColors.primary`.
  - Placeholders: "Search institution...", "Search institution type".
- **Layout:** sheet radius 26, white background, handle, a title in `mediumText` size 18, the search field at horizontal padding 22, then a 12px gap, a divider `#EEF0F3` and a `ListView.separated`. Max height is 62% of the screen (72% for type pickers).
- **Controller lifecycle:** the `TextEditingController` is a `State` field, disposed in `dispose()`, and created fresh for every opening, so queries never leak between openings.
- **Filtering:** `RecipientInstitutionId/Type.matchesQuery` trims and lowercases the query, returns everything for an empty query, and matches if the code, name/label, or `"code - name"` contains the query. Results keep source order.
- **No-results behavior:** an empty list, with no message.
- **Selection:** `onSelected(item.code)` then `Navigator.pop()`. The selected row shows a primary-tint background, w600 weight, and a `check_circle_rounded` icon.
- **Keyboard:** the sheet is wrapped in `Padding(bottom: viewInsets.bottom)` with `isScrollControlled: true`.

## 3. Reference component selected

The **Tag 26 institution picker** (both Merchant files above) is the reference. It is the most complete implementation, it is shared by six pickers, and the Merchant ID picker is SQLite-backed. Its search field styling, filtering semantics and controller lifecycle were reused.

## 4. Complete dropdown inventory

| No. | Screen | Dropdown label | File path | Widget/class | Data source | Search exists | Required action |
|---|---|---|---|---|---|---|---|
| 1 | Merchant QR | 02-51 (Merchant Informations) | `lib/features/merchant_qr/view/merchant_qr_view.dart` | `MerchantQrView._merchantSelector` → `AppDropdown<String>` | `specList.SpecList.getRange(2, 52)` | No | Add search |
| 2 | Merchant QR | 80-99 Unreserved Templates | `lib/features/merchant_qr/view/merchant_qr_view.dart` | `MerchantQrView._unreservedSelector` → `AppDropdown<String>` | `specList.SpecList.getRange(80, 99)` | No | Add search |
| 3 | Merchant QR → Tag 26 APN | 01 Institution Type | `lib/features/merchant_qr/widgets/merchant_qr_tag26_institution_type_field.dart` | `_MerchantQrTag26InstitutionTypePickerSheet` | `RecipientInstitutionTypes.all` | Yes | Keep |
| 4 | Merchant QR → Tag 26 APN | 02 Acquirer Institution ID | `lib/features/merchant_qr/widgets/merchant_qr_tag26_institution_id_field.dart` | `_MerchantQrTag26InstitutionIdPickerSheet` | SQLite via `InstitutionController` | Yes | Keep |
| 5 | Merchant QR → Tag 62 → 11 Merchant Channel | Media | `lib/features/merchant_qr/view/merchant_qr_merchant_channel_bottom_sheet.dart` | `_openOptionPicker` | `MerchantQrMerchantChannelOptions.media` | No | Add search |
| 6 | Merchant QR → Tag 62 → 11 Merchant Channel | Transaction Location | same | `_openOptionPicker` | `.transactionLocation` | No | Add search |
| 7 | Merchant QR → Tag 62 → 11 Merchant Channel | Merchant Presence | same | `_openOptionPicker` | `.merchantPresence` | No | Add search |
| 8 | Client QR | 02-51 (Merchant Informations) | `lib/features/client_qr/view/client_qr_view.dart` | `ClientQrView._clientSelector` → `AppDropdown<String>` | `specList.SpecList.getRange(2, 52)` | No | Add search |
| 9 | Client QR | 80-99 Unreserved Templates | `lib/features/client_qr/view/client_qr_view.dart` | `ClientQrView._unreservedSelector` → `AppDropdown<String>` | `getRange(80, 99)` without 80/81 | No | Add search |
| 10 | Client QR → Tag 26 | Institution Type | `lib/features/client_qr/widgets/client_qr_tag26_institution_type_field.dart` | `_ClientQrTag26InstitutionTypePickerSheet` | `RecipientInstitutionTypes.all` | Yes | Keep |
| 11 | Client QR → Tag 26 | Recipient Institution ID | `lib/features/client_qr/widgets/client_qr_tag26_institution_id_field.dart` | `_ClientQrTag26InstitutionIdPickerSheet` | `RecipientInstitutionIds.all` (static, by design) | Yes | Keep |
| 12 | EMVCo Generator → Generate Keys | Recipients Institution Type | `lib/features/emvco_generator/view/generate_keys_bottom_sheet.dart` | `_InstitutionTypePickerSheet` | `RecipientInstitutionTypes.all` | Yes | Keep |
| 13 | EMVCo Generator → Generate Keys | Recipients Institution ID | same | `_InstitutionIdPickerSheet` | `RecipientInstitutionIds.all` | Yes | Keep |
| 14 | QR-OTHERS | Select a QR Type | `lib/features/other_qr/view/other_qr_view.dart` | `OtherQrView` → `AppDropdown<String>` | `OtherQrController.qrTypes` | No | Add search |

Investigated but not present:
- **Tag 62 Additional Data Field:** only text fields plus the Merchant Channel entry (items 5–7). No selector.
- **Tag 64 Language Template:** text fields only.
- **Client APN / unreserved signature / signature dialogs:** text fields, keys or confirmations. No item selectors.
- **Other QR:** has no type-specific dropdowns.

## 5. Total number of dropdowns identified

**14** item-selection components.

## 6. Number of dropdowns already supporting search

**6** (items 3, 4, 10, 11, 12, 13).

## 7. Number of dropdowns requiring search

**8** (items 1, 2, 5, 6, 7, 8, 9, 14).

## 8. Number of dropdowns successfully updated

**8 of 8.**

## 9. Dropdowns excluded and reasons

| Component | File | Reason |
|---|---|---|
| EMVCo Generator overflow menu (Generate Keys, Generate CRC, Add Institution, debug Disable Validation) | `emvco_generator_view.dart` | Command/action menu |
| Point of Initiation radios (Merchant, Client) | `merchant_qr_view.dart`, `client_qr_view.dart` | Radio buttons; must not be converted |
| Tip or Convenience indicator radios (Merchant, Client) | same | Radio buttons |
| Scan options menu (validation toggle) | `scan/widgets/scan_glass_options_menu.dart` | Settings toggle/switch |
| Scan "show validation" checkbox | `scan/view/scan_view.dart` | Checkbox |
| Scan results list, Knowledge Base list | `scan_view.dart`, `knowledge_base_view.dart` | Display lists, not selectors |
| Privacy menu dialog, keys-required dialog, signature dialog, missing-private-key dialog | various | Informational/confirmation dialogs |
| Add Institution sheet | `institution_management/view/add_institution_bottom_sheet.dart` | Text-input form |

## 10. Exact file paths, class names, and methods

- **`lib/shared/widgets/app_dropdown.dart`:**
  - `AppDropdown<T>` gains new optional `searchText` and `searchHint` parameters. A private `_isSearchable` getter is added, and `build` changes only to wrap the existing field when search is enabled.
  - New private classes:
    - `_SearchableDropdownTrigger<T>` (`_open`, `build`)
    - `_DropdownSelection<T>`
    - `_SearchableDropdownRoute<T>` (`buildPage`, `buildTransitions`)
    - `_SearchableDropdownMenu<T>` / `_SearchableDropdownMenuState<T>` (`_filteredItems`, `_onQueryChanged`, `_scrollControllerFor`, `_initialScrollOffset`, `_select`, `build`, `dispose`)
- **`lib/features/merchant_qr/view/merchant_qr_merchant_channel_bottom_sheet.dart`:**
  - `_openOptionPicker` gains a `searchHint` argument and now builds the new `_MerchantChannelOptionPickerSheet` / `_MerchantChannelOptionPickerSheetState` (`_filteredItems`, `build`, `dispose`).
  - The three call sites in `showMerchantQrMerchantChannelBottomSheet` now pass hints.
- **`lib/features/merchant_qr/view/merchant_qr_view.dart`:** `_merchantSelector` and `_unreservedSelector` pass `searchHint`/`searchText`. New helper `_specSearchText(MerchantQrController, String id)`.
- **`lib/features/client_qr/view/client_qr_view.dart`:** `_clientSelector` and `_unreservedSelector` pass `searchHint`/`searchText`. New helper `_specSearchText(ClientQrController, String id)`.
- **`lib/features/other_qr/view/other_qr_view.dart`:** `AppDropdown` passes `searchHint: 'Search QR type...'` and `searchText: (type) => type`.

## 11. Shared components reused

- `AppDropdown` is the single shared change, covering all five menu-style dropdowns.
- The `MerchantQrTag26SheetTheme` tokens (`fieldDecoration`, `inputDecoration`, `divider`, handle, code badge) and the existing picker row design are reused in the Merchant Channel picker.
- `AppStyles.formTextStyle`, `AppStyles.normalText`, `AppStyles.mediumText`, `AppColors.primary` and `GlassTheme.borderRadiusSmall` are reused.
- The `RecipientInstitution*.matchesQuery` semantics (trim, lowercase, partial, empty matches all) are reproduced in one shared helper.

## 12. New files created

| File | Lines | Purpose |
|---|---|---|
| `lib/shared/utils/search_query.dart` | 8 | `matchesSearchQuery(query, candidates)` |
| `lib/shared/widgets/app_search_field.dart` | 83 | `AppSearchField` (same visuals as the Tag 26 picker search field) and `AppSearchNoResults` ("No matching items found.") |
| `test/searchable_dropdown_test.dart` | ~670 | 20 tests |
| `SEARCHABLE_DROPDOWN_IMPLEMENTATION_REPORT.md` | — | This report |

## 13. Existing files modified

| File | Change |
|---|---|
| `lib/shared/widgets/app_dropdown.dart` | Opt-in search (see sections 10 and 14). Without `searchText` the output is exactly as before. |
| `lib/features/merchant_qr/view/merchant_qr_merchant_channel_bottom_sheet.dart` | Search field and empty state added to the option picker |
| `lib/features/merchant_qr/view/merchant_qr_view.dart` | 2 × 2 named arguments + 1 helper |
| `lib/features/client_qr/view/client_qr_view.dart` | 2 × 2 named arguments + 1 helper |
| `lib/features/other_qr/view/other_qr_view.dart` | 2 named arguments |

The three view files already had uncommitted changes before this task; only the lines above were added to them. Compared with the pre-task `git status`, the only new entries are the two modified shared/merchant-channel files and the new files above. All earlier working-tree changes are preserved, and nothing was committed, stashed, reset or pushed.

## 14. Search filtering implementation

- **Shared matcher:** `matchesSearchQuery(query, candidates)` trims and lowercases the query. An empty or whitespace-only query matches everything. Otherwise any candidate whose lowercased text contains the query matches.
- **Spec dropdowns:** the search text is exactly the displayed label, `'${Id.padLeft(2, '0')}-${Name}'`. Searching `26` finds the Tag 26 entry, `visa`/`VISA`/`Visa` are equivalent, and `payment` or partial names work.
- **Other QR:** the search text is the displayed type name.
- **Merchant Channel:** candidates are `code`, `label` and `"code - label"`, mirroring `matchesQuery`.
- **Data integrity:**
  - Filtering builds a new list with `where(...).toList()` over the original item list.
  - Source lists, item objects, values and codes are never modified, and source order is kept.
  - Selection returns `item.value` (the original object), never a filtered index.
  - Institution SQLite data is untouched.

## 15. Search state management

- Every search `TextEditingController` belongs to a `State` that exists only while its menu or sheet is open, and it is disposed in `dispose()`. None are created in `build`.
- Each opening creates a fresh state, so the query starts empty, the full list is shown, and two dropdowns never share search text. Tests cover both.
- Closing (barrier tap, back button or selection) never changes the value; `onChanged` is called only when an item is tapped.
- The `AppDropdown` menu's `ScrollController` is created once per opening. It initially scrolls to the selected item, as `DropdownButton` does, and jumps to the top when the query changes.
- No GetX controllers were added. Existing `Obx`/`Rx` values update through the unchanged callbacks.
- Everything runs locally and offline.

## 16. UI design preservation

- **Closed `AppDropdown` field:** still rendered by the original `Container` + `DropdownButton` (same decoration, hint, selected text, icon and size). When search is enabled, that field is wrapped in `IgnorePointer` and a tap opens the searchable menu instead of the native one.
- **Opened `AppDropdown` menu:**
  - **Kept from the original:** white background, `GlassTheme.borderRadiusSmall` (12) corners, elevation 16, `menuMaxHeight` (360 for the spec lists), 48px rows, 16px horizontal padding, `AppStyles.normalText`, and each item's own `DropdownMenuItem` child widget.
  - **Added:** the search field (8px padding) and a divider at the top.
- **Merchant Channel picker:** title, handle, height (62%), rows, badge, selected tint, check icon and callbacks are unchanged. The search field and gap use exactly the reference picker's widgets and spacing.
- **Placeholders** follow the existing "Search …" convention:
  - "Search merchant field..."
  - "Search unreserved template..."
  - "Search QR type..."
  - "Search media..."
  - "Search transaction location..."
  - "Search merchant presence..."

  Existing placeholders, labels, hints and titles were not changed.
- **Empty state:** `AppSearchNoResults` shows "No matching items found." in `formTextStyle` with the existing subtitle grey (`#7A828A`).
- No theme, color, font, icon or navigation changes.

## 17. Existing selection behavior preservation

- `AppDropdown` calls the same `onChanged` with the same value `DropdownButton` would pass, including when the already-selected item is picked again.
  - So `selectedMerchant`/`selectedClientField`/`selectedUnreserved` update and `addMerchantField`/`addClientField`/`addUnreservedField` run as before.
  - Duplicate-tag prevention still works; a test selects Tag 26 twice and finds exactly one row.
- Other QR: `selectedQrType` updates and the type-specific fields appear (SMS shows "SMS Message").
- Merchant Channel: `mediaCode`/`transactionLocationCode`/`merchantPresenceCode` update through the unchanged `setSheetState` callbacks, and the selected check icon still appears on reopening.
- Defaults are unchanged: there are none; all start unselected. Validation, payload generation and QR values are unaffected.

## 18. SQLite compatibility

- `merchant_qr_tag26_institution_id_field.dart`, `AppDatabase`, `InstitutionRepository` and `InstitutionController` were **not modified**. No migration was added and the schema is unchanged.
- The existing institution tests still pass: default seeds, user-added institutions appearing in the picker, search by code and case-insensitive name, leading zeros, refresh on open, and fallback on storage failure.
- Search is read-only and never writes to the database.

## 19. Automated test results

`flutter test`: **97 passed, 0 failed** (baseline 77).

New `test/searchable_dropdown_test.dart` (20 tests):

- **Matcher:**
  - `matchesSearchQuery`: trim, case-insensitivity, partial match, empty query, code with leading zeros (`0060`), no match.
- **`AppDropdown`:**
  - Closed field unchanged with no search field visible.
  - Opening shows the search field, placeholder and all items in original order.
  - Filtering by code (`26`, `02`), partial name (`payment`), full name, case variants (`VISA`/`visa`/`Visa`/padded), and multi-match order.
  - Clearing restores all items.
  - No-results state, then recovery.
  - Selecting a filtered item passes the original value and closes.
  - Dismissing keeps the selection, and reopening has an empty query.
  - Two dropdowns have isolated search state.
  - Without `searchText` the standard menu is used.
  - On a 320×568 screen with the keyboard open, no layout exceptions.
- **Merchant QR:**
  - 02–51 search selects a tag and adds its field.
  - Search by code keeps duplicate-tag prevention.
  - 80–99 search selects a template.
- **Client QR:** 02–51 and 80–99 search select through the existing callbacks.
- **Other QR:** search by `url`, `email` (two matches in order), `sms`; the selection shows the SMS field.
- **Merchant Channel:**
  - Media search by label (`WEBSITE`) and code (`6`), no results, clear, select, and reopening with an empty query and the check icon.
  - Location and presence searches are independent.
- **Existing searchable pickers:** Merchant institution-type picker search/select; Generate Keys institution-ID search/select.

The earlier suites still pass: institution database and UI, Generate CRC, QR generation and validation, scan/template, image layout, accessibility, and the app smoke test.

Test note: the view-level tests ignore `RenderFlex overflowed` reports only, as the institution UI tests already did. Under the test font, existing fixed-width rows overflow (for example the 180px "Generate" button). The small-screen `AppDropdown` test does not ignore any errors.

## 20. Analyzer results

`flutter analyze`: **0 errors, 0 warnings, 160 infos**, identical to the pre-task baseline. All 160 are existing infos (mostly deprecated `Radio.groupValue`/`onChanged`); none are in new code. `flutter analyze` exits with code 1 because of those infos, before and after.

Other checks:
- `git diff --check` is clean apart from Git's LF→CRLF notices on files that were already modified.
- `dart format` was applied to the new files only. Formatter changes to unrelated lines in the Merchant Channel file were reverted.

## 21. Remaining limitations

- **`AppDropdown` menu position:** Flutter's `DropdownButton` menu cannot host a text field. The searchable menu is therefore a custom popup anchored directly **below** the field (or above it when there is more room), the same width as the field. The native menu instead overlays the field at the selected item. The closed field, menu styling and item widgets are unchanged.
- **Keyboard behavior:** when the keyboard opens, the popup shrinks to the space above the keyboard and may flip above the field.
- **No-results message:** the six pre-existing searchable pickers still show an empty list rather than "No matching items found.". They were left unchanged because they already had working search and the task said not to modify them.
- **Placeholder wording:** "Search institution type" in the existing type pickers has no ellipsis, unlike the newer placeholders. It was not changed.
- **No device testing:** not verified on physical Android/iOS devices or with real IMEs. See section 22.

## 22. Manual testing instructions

Run `flutter run` on a phone or emulator.

1. **Merchant QR → 02-51 dropdown:**
   - The closed field should look unchanged. Tap it: a search field "Search merchant field..." appears above the familiar list.
   - Type `26` and confirm the Tag 26 entry appears. Type `visa`, then `VISA`, and confirm identical results.
   - Clear the text and confirm the full list returns. Type `zzz` and confirm "No matching items found.".
   - Select an item: its field is added. Select the same tag again: the duplicate toast appears.
2. **Merchant QR → 80-99 dropdown:** search by number (e.g. `98`) and select. The template row is added.
3. **Client QR:** repeat steps 1–2 for the 02-51 and 80-99 dropdowns.
4. **QR-OTHERS → Select a QR Type:** search `sms` and select. The "SMS Message" field appears. Search `email` and confirm both EMAIL entries in their original order.
5. **Merchant QR → Tag 62 → 11 Merchant Channel:** open Media, Transaction Location and Merchant Presence. Search by label and by code, select, reopen, and confirm the query is empty and the check icon marks the selection.
6. **Unchanged pickers:** confirm the Tag 26 Institution Type / Acquirer Institution ID pickers (Merchant and Client) and Generate Keys pickers behave as before. Search an institution added via **Add Institution** in the Merchant Acquirer picker.
7. **Dismissal:** tap outside each opened menu or press Back. The selected value must not change.
8. **Keyboard:** on a small device, with the keyboard open, confirm the list stays visible and scrollable, and that the keyboard closes after a selection.
9. **QR output:** generate Merchant, Client and Other QR codes and confirm the payloads match those produced before the change for the same selections.
