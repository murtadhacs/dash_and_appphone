# Staff accounts, roles and permissions (الحسابات والصلاحيات)

**API 1.23.0, 2026-12-22. Admin dashboard only; nothing changes in the parent app.**

**Breaking for the dashboard:**
- **Everyone logs in again once** after the deploy: older admin tokens get 401.
- **Any admin call can answer 403 `Missing permission: <name>`.**
- **`parent_phone` in `GET /api/admin/students` is optional:** it is absent for an account without `students.view_contacts`.

`openapi.yaml` in this folder is a **self-contained** spec of the new endpoints and the login. The full contract remains `flutter_api.yaml`, where every admin operation names its permission in `x-required-permission`.

> RULES.md names this file `openapi-fragment.yaml`; this task asked for `openapi.yaml`. Same content: a self-contained extract.

## What it is

Until now the school had one shared admin login. Now **each staff member has their own account**, and what an account may do comes from its **roles**:

| Role | For | Can |
|---|---|---|
| `manager` | the school manager | everything, always (can't be edited or deleted) |
| `assistant` | daily operations | students, parents, attendance, closures, schedule, banners, broadcasts, teachers, devices, read settings; **no** money, accounts or activity log |
| `accountant` | money | the student list (names only), tuition, expenses, salaries, reports |
| `viewer` | read-only | lists of students (names only), attendance, teachers, devices, schedule, closures, banners, the broadcast log |

The manager can add roles with any set of the **36 assignable permissions** (`GET /api/admin/permissions`, grouped by `group` for display). The 37th, `accounts.manage`, belongs to the manager role alone: only managers manage accounts and roles. Accounts that existed before this release are managers.

## How the dashboard uses permissions

- **Read `permissions` from the login response** (and `GET /api/admin/me` after a restart). Never decide by role name: roles can be edited.
- **Hide** a menu entry, screen or button whose permission is missing. Each operation's permission is in `x-required-permission`; `a|b` means either one is enough.
- **The server still decides.** On 403 `Missing permission: …` show "ليس لديك صلاحية لهذا الإجراء". **Don't sign out on 403.**
- **401 means the session ended:** logged out, the password changed, the account was deactivated or got a new activation code. Go back to login.

**Data and actions that depend on permissions** (the screen stays, the content changes):

| Without | Effect |
|---|---|
| `students.view_contacts` | the students list has no `parent_phone` key; the Excel export shows `-`; the broadcast log's `parent_phone` is `null`. When editing a student, leave `parent_phone` (and `parent_name` if unchanged) out of `PUT /api/admin/students`: that keeps the current parent |
| `parents.reset_pin` | saving a student with `parent_pin` for an **existing** parent → 403. A new parent's first PIN needs only `students.create`/`students.edit`. Hide the PIN field for an existing parent |
| `parents.edit` | saving a student with a **different** `parent_name` for an existing parent → 403, and with any **other** `parent_phone` (moving the student to another parent, registered or not) → 403. Keep the name and phone read-only |
| `tuition.change_year` | `PUT /api/admin/settings` with `academic_year` → 403 |
| `settings.edit` | `PUT /api/admin/settings` with any other key → 403 |
| `salaries.view` / `expenses.view` | the expenses list and its total leave out salary / other rows |
| `salaries.edit` / `expenses.edit` | recording or voiding a salary / another expense → 403. Offer only the allowed categories (`is_salary`) |
| `broadcasts.send` | creating or cancelling a closure with `notify` (default **true**) → 403. Send `notify: false` and hide the switch |

## Accounts (`accounts.manage`)

- **List:** `GET /api/admin/accounts` → `{id, username, display_name, status, roles, created_at}`. `status`: `active`, `pending` (not activated yet) or `inactive`.
- **Create:** `POST /api/admin/accounts` with `username`, optional `display_name` and `role_ids` (at least one).
  - The username is 3–50 characters: lowercase letters, digits, `.`, `-` and `_`. It is stored in lowercase, is unique ignoring case (409), and **can't be changed later**.
  - The answer holds `activation_code` and `activation_expires_at`.
- **Edit:** `PUT /api/admin/accounts` with `id` and any of `display_name` (`""` clears it; leaving it out or `null` keeps it), `role_ids` (replaces the roles) and `is_active`.
  - **Accounts are never deleted:** deactivate instead.
  - You can't deactivate yourself (403).
  - Deactivating signs the account out for good: after reactivation it logs in again, and a pending account needs a new activation code.
- **New activation code:** `POST /api/admin/accounts/activation-code` with `id`. Use it to reset a forgotten password or replace a lost code.
  - The account turns `pending`: its password and sessions stop working.
  - Not for your own account (403): use the password change.
  - Not for an inactive account (409): reactivate it first.
- **Safeguard:** 409 `At least one active account must keep the manager role` if the change would leave no active manager.

## The activation code

- Show it **once**, large, as `XXXXX-XXXXX` (it uses no 0, O, 1, I or L), with a copy button and its expiry: 48 hours. **The server can't show it again.**
- Hand it over in person or by a private message, together with the username.
- **Activation screen (before login, "تفعيل الحساب"):** username, code and new password, entered twice in the app. It calls `POST /api/admin/activate` without a token. Accept the code in lowercase, with spaces, or without the dash.
- On 200 the staff member **logs in** with the new password; activation returns no token.
- **Every failure is the same 400 `Invalid or expired activation code`:** wrong, expired, already used, replaced by a newer one, unknown username, or 5 wrong tries. Say "الرمز غير صالح أو منتهي، اطلب رمزًا جديدًا من المدير". 429 means too many tries: wait.

## Passwords

- **10 to 72 bytes** (UTF-8; Arabic letters count 2 bytes), and not equal to the username. Otherwise 400 `new_password must be 10 to 72 bytes and differ from the username`.
- **My account:** `PUT /api/admin/me/password` with `current_password` and `new_password`.
  - A wrong current password gives 401 `current_password is incorrect`. **Don't sign out on it:** this is the one 401 that doesn't mean the session ended.
  - On 200, store `data.token`. Every other session of the account ends.

## Roles (`accounts.manage`)

- `GET /api/admin/roles` returns `{id, name, description, is_system, permissions, account_count}`. Show `is_system` (manager) as read-only.
- `POST` with `name`, optional `description` and `permissions`. `PUT` with `id` and any of them; `permissions` replaces the whole set.
- `DELETE /api/admin/roles?id=` works only when no account holds the role. Otherwise 409; `account_count` tells you in advance.
- An unknown permission name gives 400, and so does `accounts.manage` (manager role only); a duplicate role name gives 409.

## Screens

1. **Accounts:** list with a status chip, add (roles multi-select, then the code dialog), edit (name, roles), deactivate/reactivate, "رمز تفعيل جديد".
2. **Roles:** list with account counts; add/edit with permissions grouped by `group`; manager read-only; delete disabled while `account_count > 0`.
3. **Account activation** (from the login screen).
4. **My account:** name, roles, password change.
5. **Everywhere:** menus and buttons follow `permissions`; 403 shows a message.

## Activity log

New codes: `account.create`, `account.update`, `account.activation_code`, `role.create`, `role.update`, `role.delete`, `me.password_change`, `activate.success`, `activate.failed`. The new targets are `admin` and `role`. Refused requests (403) are recorded too. The log never holds a code or a password.
