defmodule Casca.Repo.Migrations.CreateAttendanceRecords do
  use Ecto.Migration

  def change do
    create table(:attendance_records) do
      add :employee_id, references(:employees, on_delete: :restrict), null: false
      add :site_id, references(:sites, on_delete: :restrict), null: false
      add :recorded_by_user_id, references(:users, on_delete: :nilify_all)

      add :date, :date, null: false
      add :shift, :string, null: false
      add :clocked_in_at, :utc_datetime, null: false
      add :clocked_out_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create index(:attendance_records, [:employee_id])
    create index(:attendance_records, [:site_id])
    create index(:attendance_records, [:date])
    create index(:attendance_records, [:site_id, :date])

    # One attendance row per (employee, date, shift) — blocks double clock-ins.
    create unique_index(
             :attendance_records,
             [:employee_id, :date, :shift],
             name: :attendance_records_employee_date_shift_unique_index
           )

    create constraint(:attendance_records, :shift_valid,
             check: "shift IN ('day', 'night')"
           )

    create constraint(:attendance_records, :clocked_out_after_in,
             check: "clocked_out_at IS NULL OR clocked_out_at >= clocked_in_at"
           )
  end
end
