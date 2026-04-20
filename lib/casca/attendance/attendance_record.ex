defmodule Casca.Attendance.AttendanceRecord do
  use Ecto.Schema
  import Ecto.Changeset

  alias Casca.Accounts.User
  alias Casca.Employees.Employee
  alias Casca.Sites.Site

  @shifts [:day, :night]

  schema "attendance_records" do
    field :date, :date
    field :shift, Ecto.Enum, values: @shifts, default: :day
    field :clocked_in_at, :utc_datetime
    field :clocked_out_at, :utc_datetime

    belongs_to :employee, Employee
    belongs_to :site, Site
    belongs_to :recorded_by_user, User

    timestamps(type: :utc_datetime)
  end

  def shifts, do: @shifts

  @doc """
  Full changeset — used when creating an attendance row on clock-in.
  """
  def changeset(record, attrs) do
    record
    |> cast(attrs, [
      :employee_id,
      :site_id,
      :recorded_by_user_id,
      :date,
      :shift,
      :clocked_in_at,
      :clocked_out_at
    ])
    |> validate_required([:employee_id, :site_id, :date, :shift, :clocked_in_at])
    |> validate_inclusion(:shift, @shifts)
    |> validate_clock_order()
    |> assoc_constraint(:employee)
    |> assoc_constraint(:site)
    |> unique_constraint([:employee_id, :date, :shift],
      name: :attendance_records_employee_date_shift_unique_index,
      message: "already clocked in for this shift"
    )
    |> check_constraint(:clocked_out_at,
      name: :clocked_out_after_in,
      message: "must be after clock-in"
    )
  end

  @doc """
  Clock-out changeset — only touches `clocked_out_at`.
  """
  def clock_out_changeset(record, attrs) do
    record
    |> cast(attrs, [:clocked_out_at])
    |> validate_required([:clocked_out_at])
    |> validate_clock_order()
    |> check_constraint(:clocked_out_at,
      name: :clocked_out_after_in,
      message: "must be after clock-in"
    )
  end

  defp validate_clock_order(changeset) do
    in_at = get_field(changeset, :clocked_in_at)
    out_at = get_field(changeset, :clocked_out_at)

    case {in_at, out_at} do
      {%DateTime{} = i, %DateTime{} = o} ->
        if DateTime.compare(o, i) == :lt do
          add_error(changeset, :clocked_out_at, "must be after clock-in")
        else
          changeset
        end

      _ ->
        changeset
    end
  end
end
