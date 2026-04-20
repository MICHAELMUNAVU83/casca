# Casca Limited — Build Todos

Phased breakdown of tasks. Work through phases in order — each phase builds on the previous.

---

## Phase 1 — Project Setup & Foundation

- [x] Create new Phoenix project: `mix phx.new casca --live`
- [x] Configure PostgreSQL database in `config/`
- [x] Add dependencies to `mix.exs`: `bcrypt_elixir`, `phx_gen_auth` (or equivalent)
- [x] Set up Tailwind CSS (comes with Phoenix by default — verify config)
- [x] Create base layout (`root.html.heex`) with minimal, clean shell (nav + content area)
- [x] Set up a shared `CoreComponents` module for buttons, inputs, badges, tables
- [x] Configure `mix phx.gen.auth` for user authentication (email + password)
- [x] Run migrations for auth tables
- [x] Add a seed file with: 1 admin user _(classifications deferred until the Classification schema lands in Phase 3)_

---

## Phase 2 — Role-Based Access Control

- [x] Add `role` field to `users` table (enum: `leadership`, `general_manager`, `site_manager`, `accounts`)
- [x] Write a `Casca.Accounts` context function to fetch user by role
- [x] Create a `require_role/2` plug or LiveView hook to guard routes by role
- [x] Define role permission matrix in a dedicated module (`Casca.Policy`)
- [x] Redirect unauthorised users to a clean "Access Denied" page
- [x] Update seed to include one user per role for testing

---

## Phase 3 — Sites & Employee Classifications

- [x] Generate `Site` schema and migration: `id`, `name`, `location`, `active`
- [x] Generate `Classification` schema and migration: `id`, `name`, `daily_rate` (Decimal)
- [x] Build LiveView CRUD for Sites (Leadership / GM only)
- [x] Build LiveView CRUD for Classifications (Leadership only)
  - [x] List view with name and daily rate
  - [x] Inline edit for daily rate
  - [x] Add new classification form
- [x] Seed default classifications (Foreman, Mason, Welder, etc.) with placeholder daily rates

---

## Phase 4 — Employee Management

- [x] Generate `Employee` schema and migration:
  - `name`, `phone`, `id_number`, `classification_id`, `site_id`
  - `employment_type` (enum: `daily`, `contract`)
  - `active` (boolean)
- [x] Build `Casca.Employees` context with: `list_employees/1`, `get_employee!/1`, `create_employee/1`, `update_employee/2`, `deactivate_employee/1`
- [x] Build Employee list LiveView
  - [x] Search/filter by name, classification, site
  - [x] Status badge (active / inactive)
  - [x] Pagination or infinite scroll
- [x] Build Employee detail / edit LiveView
- [x] Build Add Employee form (with classification and site dropdowns)
- [x] Restrict employee management to GM and Leadership roles

---

## Phase 5 — Attendance Tracking

- [x] Generate `AttendanceRecord` schema and migration:
  - `employee_id`, `site_id`, `date`, `shift` (enum: `day`, `night`)
  - `clocked_in_at` (datetime), `clocked_out_at` (datetime, nullable)
  - `recorded_by_user_id`
- [x] Build `Casca.Attendance` context:
  - `clock_in/3` — creates record with `clocked_in_at`, validates no duplicate for same day+shift
  - `clock_out/2` — updates `clocked_out_at`
  - `valid_day?/1` — returns true only if both in and out are present
  - `list_for_week/2` — returns all records for a given site and week
- [x] Build Attendance Dashboard LiveView (main screen for site managers)
  - [x] Show today's employee list with clock-in/out status
  - [x] Clock In button per employee (disabled if already clocked in)
  - [x] Clock Out button per employee (disabled if not clocked in or already clocked out)
  - [x] Shift toggle (Day / Night)
  - [x] Date picker (default today)
- [x] Attendance history view (filterable by employee, site, date range)
- [x] Add validation: warn if clock-out is missing at end of day

---

## Phase 6 — Payroll Calculation

- [ ] Generate `PayrollRun` schema and migration:
  - `week_start` (date), `week_end` (date), `status` (enum: `draft`, `approved`, `paid`)
  - `created_by_user_id`, `approved_by_user_id`
- [ ] Generate `PayrollEntry` schema and migration:
  - `payroll_run_id`, `employee_id`
  - `days_worked` (integer), `daily_rate` (Decimal), `attendance_total` (Decimal)
  - `contract_amount` (Decimal, nullable), `total_amount` (Decimal)
- [ ] Build `Casca.Payroll` context:
  - `generate_payroll_run/1` — takes week dates, calculates pay from valid attendance records
  - `get_payroll_run/1`, `list_payroll_runs/0`
  - `approve_payroll_run/2` — marks approved, records approver
  - `mark_paid/1`
- [ ] Build Payroll LiveView (GM / Leadership / Accounts)
  - [ ] "Generate Payroll" action for a given week
  - [ ] Table: employee name, classification, days worked, rate, total
  - [ ] Totals row at bottom
  - [ ] Approve / Mark as Paid actions (role-gated)
  - [ ] Status badge (Draft / Approved / Paid)
- [ ] Handle contract employees — display contract amount separately, not calculated from attendance

---

## Phase 7 — Reports

- [ ] Weekly attendance summary: per employee, total valid days, missing clock-outs
- [ ] Payroll history: list of all payroll runs with week, total payout, status
- [ ] Employee report: attendance and pay history for a single employee
- [ ] Export payroll to CSV (simple `StreamData` or manual CSV generation)
- [ ] Print-friendly payroll view (Tailwind `print:` utilities)

---

## Phase 8 — Polish & UX

- [ ] Responsive layout — test on mobile (375px) for site manager use case
- [ ] Empty states for all list views ("No employees found", etc.)
- [ ] Flash notifications for all actions (success / error)
- [ ] Confirm dialogs for destructive actions (deactivate employee, delete record)
- [ ] Loading states on LiveView actions (disable buttons while saving)
- [ ] Page titles and breadcrumbs for navigation clarity
- [ ] Favicon and basic branding (company name in nav)
- [ ] 404 and 500 error pages

---

## Phase 9 — Testing & Deployment Prep

- [ ] Write context unit tests (`Casca.Attendance`, `Casca.Payroll`)
- [ ] Write LiveView integration tests for critical flows (clock in/out, payroll generation)
- [ ] Test role access — ensure each role can only access permitted routes
- [ ] Configure `runtime.exs` for production env vars (DATABASE_URL, SECRET_KEY_BASE)
- [ ] Set up `Dockerfile` or Fly.io `fly.toml` for deployment
- [ ] Run final seed on staging, verify payroll calculation end-to-end

---

## Backlog / Future Enhancements

- [ ] SMS notification to employee on payroll approval (via Africa's Talking or Twilio)
- [ ] Multi-site support — employee can work across multiple sites in a week
- [ ] Leave management (sick days, unpaid leave)
- [ ] Overtime calculation (hours beyond standard shift)
- [ ] Audit log — track who clocked in/out and when records were edited
- [ ] Mobile PWA wrapper for offline clock-in capability
