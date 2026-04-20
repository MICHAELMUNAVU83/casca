# Casca Limited — Employee & Payroll Management System

## Project Overview

A minimalistic, clean, and easy-to-use web application for **Casca Limited**, a construction company, to manage employees and process weekly payroll based on attendance data.

Built with **Elixir**, **Phoenix LiveView**, and **Tailwind CSS**.

---

## Tech Stack

- **Backend:** Elixir + Phoenix Framework
- **Frontend:** Phoenix LiveView + Tailwind CSS
- **Database:** PostgreSQL (via Ecto)
- **Auth:** phx_gen_auth (or custom session-based auth)

---

## Core Features

### 1. Authentication & Role-Based Access Control (RBAC)

Three access levels:

| Role                       | Permissions                                                   |
| -------------------------- | ------------------------------------------------------------- |
| **Leadership**             | Full access — view all reports, approve payroll, manage roles |
| **General Manager**        | Manage employees, view attendance, run payroll                |
| **Site Manager / Foreman** | Clock employees in/out, view their site's attendance          |

Accounts (finance staff) also get access to payroll data.

---

### 2. Employee Management

- Add, edit, deactivate employees
- Assign employees to a **classification** (role/trade)
- Assign employees to a **site/project**
- Support for **custom employee classifications** (admin-configurable)

**Default employee classifications:**

- Leadership: Foremen, Site Supervisors, Accounts
- Trades: Welders, Masons, Steel Fixers, Electricians, Plumbers, Carpenters
- General Labour: Casuals ("Mtu wa mkono")

---

### 3. Attendance Tracking

- Clock **in** and clock **out** per employee per day
- **Important rule:** A day's pay is only valid if the employee clocks OUT — clock-in alone is not sufficient
- Two shift types: **Day Shift** and **Night Shift**
- Attendance entries tied to a specific site/project and date

---

### 4. Payroll Calculation

- Pay period: **Weekly**
- Pay is calculated based on valid attendance records (clock-in + clock-out pairs)
- Each employee classification has a configurable **daily rate**
- System calculates total weekly pay per employee from valid attendance days
- Support for **contract-based work** (fixed price, not daily rate — separate from attendance-based pay)

---

### 5. Reports & Payroll Export

- Weekly payroll summary per employee
- Attendance report by employee, site, or date range
- Payroll approval workflow (manager approves before payout)

---

## Design Principles

- **Minimalistic UI** — clean, uncluttered layouts with clear hierarchy
- **Mobile-friendly** — site managers clock employees in/out on-site via phone
- **Fast and real-time** — use LiveView for attendance and payroll pages
- Neutral colour palette with subtle accent colours (no flashy design)
- Clear status indicators (clocked in, clocked out, absent, contract)

---

## Data Models (Suggested)

```
User (id, name, email, password_hash, role)
Employee (id, name, phone, classification_id, employment_type [:daily | :contract], site_id, active)
Classification (id, name, daily_rate)
Site (id, name, location)
AttendanceRecord (id, employee_id, site_id, date, shift [:day | :night], clocked_in_at, clocked_out_at, recorded_by_user_id)
PayrollRun (id, week_start, week_end, status [:draft | :approved | :paid], approved_by_user_id)
PayrollEntry (id, payroll_run_id, employee_id, days_worked, daily_rate, total_amount, contract_amount)
```

---

## Project Structure (Phoenix Conventions)

```
lib/
  casca/           # Business logic (contexts)
    accounts.ex
    employees.ex
    attendance.ex
    payroll.ex
  casca_web/       # Phoenix web layer
    live/          # LiveView modules
    components/    # Reusable UI components
```

---

## Notes for Implementation

- Use **Phoenix LiveView** for attendance clocking and payroll dashboard (real-time feel)
- Use **Ecto changesets** with validation for all data entry
- Build a reusable **DataTable component** for lists (employees, attendance, payroll)
- Seed the database with the default employee classifications and a demo admin user
- All monetary values stored in integer cents or as `Decimal` — never floats
