# Dashboard design reference

For new screens (staff accounts, activation, my account). They must look like the existing ones and add no new styles.

- Code paths are relative to `alrhman_dashboard/lib/` and are the truth for values. `screenshots/` shows layout only; never measure from it.
- Best code to copy: **`screens/teachers_screen.dart`** (list page) and **`widgets/devices/device_form_dialog.dart`** (dialog).

## 1. Colours (`core/app_colors.dart`)

Always use the token, never the hex value.

| Token | Value | Use |
|---|---|---|
| `primary` | `#00236F` | Sidebar, active tab, `primary` button |
| `brand` | `#1E3A8A` | Icons in dialogs, KPI tiles and cards; focused field border |
| `amber` | `#FEA619` | The one main action on a page or dialog; active sidebar item |
| `canvas` | `#F0F1F3` | Table header, fields inside a filter card, summary boxes |
| `background` | `#F0F1F3` | Page background |
| `surface` | white | Cards, dialogs, form fields |
| `line` | `#E2E8F0` | All borders and dividers |
| `text` / `textSub` / `textMuted` | `#151C27` / `#444651` / `#757682` | Main text / labels and body / hints, subtitles, "—" |
| `outline` | `#C5C5D3` | Empty-state icon, switch when off |
| `tint` | `#E7EEFE` | Info notes, neutral blue pills |
| `green` on `okBg` | `#10B981` on `#ECFDF5` | Success, active |
| `warnText` on `warnBg` | `#D98600` on `#FFFBEB` | Warning, pending, unsaved |
| `red` on `badBg` | `#EF4444` on `#FEF2F2` | Destructive action, failed or cancelled |
| `redDark` | `#DC2626` | Error text |
| `rowHover` | `#F8FAFC` | Table row hover (built into `UiTable`) |

## 2. Typography

Font: **Cairo**, set in `core/app_theme.dart`. `monospace` is only for codes, serials and passwords. Text styles are written inline, so use these:

| Role | Size / weight | Colour |
|---|---|---|
| Page title (`PageHeader`) | 26 bold | `text` |
| Login card title | 28 bold | `text` |
| Dialog title (`AppDialog`) | 20 bold | `text` |
| Card title (`CardTitle`) | 18 bold | `text` |
| Name in a table (`PersonCell`), button | 14 w600 | `text` |
| Field input, dialog message | 14 | `text` / `textSub` |
| Table cell | 13 | `text` |
| Field label, table header, tab | 13 w600 | `textSub` (selected tab: white) |
| Help text, subtitle | 12 | `textMuted` |
| Pill | 12 w600 | by tone |
| KPI value / label | 26 bold / 12 | `text` / `textMuted` |

## 3. Spacing and radius

| Where | Use |
|---|---|
| Header to first block | 24 |
| Between page blocks (tabs, filter card, KPIs, table) | 20 |
| Between fields | 16 |
| Label to field, field to help text | 6 |
| Between filters or buttons in a row; icon to text | 12; 8 |
| `AppCard` padding | 24 by default; filter card 16; table card `fromLTRB(20, 12, 20, 8)` |

Radius: `AppRadius.card` (24) for cards and dialogs, `AppRadius.control` (14) for buttons, fields and boxes. Pills are fully round. Page padding and the page's 32 corner come from `app_shell.dart`; do not add them in a screen.

## 4. Shared widgets

| Widget | When | File |
|---|---|---|
| `PageHeader` | Top of every page. `badge` = count or state, `actions` = secondary buttons, `cta` = the one amber button. Clock, day status and logout are automatic. | `widgets/layout/app_header.dart` |
| `AppButton` | Every text button. `amber` = main action, `outline` = secondary or cancel, `danger` = confirm something destructive, `dangerSoft` = destructive button inside a row, `primary` = the only button of a closing dialog, `soft` = retry. `small` inside rows and cards. | `widgets/common/app_button.dart` |
| `IconActionButton` | Row actions in a table, always with `tooltip`. `.danger` for destructive ones. | same file |
| `AppDialog` | Every dialog, with icon, title and subtitle. Buttons go in `DialogActions`: **cancel first, main action last** in the list; it then shows the main one at the far right. | `widgets/common/app_dialog.dart` |
| `DialogNote` | Coloured note or error in a dialog or card (`info`, `warn`, `ok`, `bad`). | same file |
| `AppTextField` + `FieldLabel` | Every field, label above it. `requiredField` adds the check, `FieldLabel(required: true)` adds the red star. `ltr: true` for usernames, codes, phones and passwords; `mono` for codes. | `widgets/common/app_text_field.dart` |
| `AppDropdown` | Pick one value. Never give an option the value `null` (see section 7). | `widgets/common/app_dropdown.dart` |
| `ConfirmCheck` | Checkbox with text. Use a column of these to pick several roles; there is no multi-select widget. | `widgets/accounts/accounts_widgets.dart` |
| `Pill.tone` | Status or count. `ok` active, `warn` pending, `gray` inactive or neutral, `bad` cancelled or failed, `tint` count or number. | `widgets/common/pill.dart` |
| `UiTable` | Every table. `PersonCell` + `LetterAvatar` for people, `LtrText` for numbers, dates and usernames. | `widgets/ui/ui_table.dart` |
| `KpiTile` in `KpiGrid` | Totals above a table, only when the numbers help. | `widgets/ui/kpi_tile.dart` |
| `SegTabs` | Two or more views of one page. | `widgets/ui/seg_tabs.dart` |
| `AppCard` | Every white block. It brings its own shadow; add no others. | `widgets/common/app_card.dart` |
| `LoadingView`, `ErrorView`, `EmptyView` | Page states (section 5). | `widgets/common/async_states.dart` |
| `showAppToast` | Short result after an action. | `widgets/common/app_toast.dart` |

Icons: `LucideIcons` only.

## 5. Page patterns

**List page with table** (`05-teachers.png`; with KPIs `06-tuition.png`)
`PageHeader`, then optional `SegTabs`, filter card, optional `KpiGrid`, and the table card. Filters sit in a `Wrap` with `fill: AppColors.canvas`. The actions column is last, `flex: 2, minWidth: 110`. Missing values show "—".

**Add/edit dialog** (`07-expenses-dialog.png`, `04-student-dialog.png`)
- One dialog for both add and edit. Width 540 for one column, 640 for two.
- `barrierDismissible: false`. While saving, disable the buttons and closing, and change the label to «جارٍ الحفظ...».
- A server error keeps the dialog open and shows `DialogNote(tone: NoteTone.bad)` at the top. On success, close, show a toast and reload the list.

**Confirm dialog** (`09-confirm-dialog.png`, which also asks for a reason)
Use `showConfirmDialog` with `danger: true` for destructive actions. The message says what happens next. Cancel is «تراجع».

**One-time code** (no screenshot; copy `widgets/students/pin_reveal_dialog.dart`)
Width 480: large monospace LTR code in a `canvas` box, a small outline copy button, a `warn` note that it cannot be shown again, and one `primary` «إغلاق» button.

**Form page** (`08-settings.png`, `screens/settings_screen.dart`)
Large title and a short description at the right, one card (max width 760) at the left. Save is amber, undo is outline; both are disabled until something changes. The header badge shows saved or unsaved.

**Before login** (`01-login.jpg`, `screens/login_screen.dart`, `widgets/login/login_form_panel.dart`)
White card (padding 36, max width 440, or 460 on narrow screens) with the logo, title 28, subtitle, fields, a full-width amber button of height 50 and a small help line. The error box sits above the fields. From 1024px the navy brand panel is at the right; below that it goes under the card.

**States** (no screenshots)
- First load: `LoadingView` under the header. Later loads keep the data and show `LinearProgressIndicator(minHeight: 2)`.
- Failed first load: `ErrorView` with retry. Empty list: `EmptyView` with a fitting icon, inside the table card.
- Success toast: the defaults. Error toast: `icon: LucideIcons.circleAlert, iconColor: AppColors.red`.

## 6. RTL, wording and small screens

**RTL.** It comes from the Arabic locale. Use `EdgeInsetsDirectional`, `AlignmentDirectional` and `start`/`end`, never left/right. Digits are Latin. Give LTR values `LtrText`, or `ltr: true` on fields and pills.

**Wording** (simple formal Arabic)

| Item | Style | Examples |
|---|---|---|
| Page title | Noun | «المعلمون»، «الأجهزة» |
| Button and dialog title | Verbal noun + object | «إضافة معلم»، «تعديل بيانات المعلم»، «حفظ المصروف» |
| Cancel | «إلغاء» in forms, «تراجع» in confirmations | |
| Destructive confirm | «نعم، …» + verb | «نعم، عطّل الجهاز» |
| In progress | «جارٍ …...» with three dots | «جارٍ الحفظ...» |
| Success toast | «تم / تمت …», no full stop | «تمت إضافة المعلم» |
| Error | «تعذر …» + what to do | «تعذر تنفيذ العملية، حاول مرة أخرى» |
| Placeholder | «مثال: …» | «مثال: المدخل الرئيسي» |
| Required field | «هذا الحقل مطلوب» | |

«الحسابات» in the menu already means finance, so staff accounts need a distinct label.

**Below 1024px** (`11-mobile-drawer.png`)
- The sidebar becomes a drawer opening from the right; `PageHeader` shows the menu button and wraps its tools by itself.
- Page padding drops from 32 to 16 below 768px.
- `UiTable` scrolls sideways once its columns' `minWidth` no longer fits, so set `minWidth` on every column. `KpiGrid` reflows by itself.
- Use `LayoutBuilder` to stack two-column form rows below 520px, as in `widgets/teachers/teacher_form_dialog.dart`.

## 7. Do not

- **Do not reuse the overview's coloured quick cards** (`02-overview.png`). They belong to that page only.
- **Do not write hex colours in screens**, as the sidebar does. Use tokens.
- **Do not use `border`, `surfaceMuted` or `accentSoft`.** They repeat `line`, `canvas` and `tint`.
- **Do not add font sizes or radii.** Ignore the scattered 12, 16, 18, 20 and 28 radii outside shared widgets.
- **Do not put filters straight on the page** (`03-students.png`). Use the filter card from `05-teachers.png`.
- **Do not use a `null` option in `AppDropdown`.** It ignores `null`, so picking «الكل» again does nothing. Use a real value such as `'all'`, as in `students_screen.dart`.
- **Do not make the actions column `flex: 1`.** Its title is cut off in `05-teachers.png`.
- **Do not build custom text fields or error boxes** like the login and student forms. Use `AppTextField` and `DialogNote`.
- **Do not pass a green `background` to toasts**, as settings and attendance do. Keep the default.
- **Do not mix «…» and «...»** in progress labels. Use three dots.
- **Do not write counts like «2 معلماً».** Use «العدد: 2», which is correct for any number.
- **Do not use** `AppDataTable`, `AppAvatar`, `SectionTitle` or `ClippedText`. They are unused leftovers.
