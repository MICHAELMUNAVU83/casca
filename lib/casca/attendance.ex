defmodule Casca.Attendance do
  @moduledoc """
  The Attendance context — daily clock-in/out records for employees.

  Business rule: a day only counts toward pay when both `clocked_in_at` and
  `clocked_out_at` are present. Clock-in alone is not payable. One record per
  (employee, date, shift) — enforced at the DB with a unique index.
  """

  import Ecto.Query, warn: false

  alias Casca.Accounts.User
  alias Casca.Attendance.AttendanceRecord
  alias Casca.Employees.Employee
  alias Casca.Repo

  @type shift :: :day | :night

  @doc """
  Clock an employee in for a given date/shift.

  `attrs` may carry:
    * `:date` — defaults to today (UTC)
    * `:shift` — defaults to `:day`
    * `:clocked_in_at` — defaults to `DateTime.utc_now/0`
    * `:recorded_by_user_id` / `:recorded_by_user` — who pressed the button

  Returns `{:ok, record}` or `{:error, changeset}`. Also returns an error
  changeset when the employee is already clocked in for the same day+shift
  (the unique index surfaces as a `:employee_id` constraint error).
  """
  @spec clock_in(Employee.t(), map(), User.t() | nil) ::
          {:ok, AttendanceRecord.t()} | {:error, Ecto.Changeset.t()}
  def clock_in(%Employee{} = employee, attrs \\ %{}, recorded_by \\ nil) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    defaults = %{
      employee_id: employee.id,
      site_id: employee.site_id,
      date: Date.utc_today(),
      shift: :day,
      clocked_in_at: now,
      recorded_by_user_id: user_id(recorded_by)
    }

    params = Map.merge(defaults, normalise_attrs(attrs))

    %AttendanceRecord{}
    |> AttendanceRecord.changeset(params)
    |> Repo.insert()
    |> preload_on_success()
  end

  @doc """
  Clock out an existing attendance record. `clocked_out_at` defaults to now.
  """
  @spec clock_out(AttendanceRecord.t(), DateTime.t() | nil) ::
          {:ok, AttendanceRecord.t()} | {:error, Ecto.Changeset.t()}
  def clock_out(%AttendanceRecord{} = record, at \\ nil) do
    at = at || DateTime.utc_now() |> DateTime.truncate(:second)

    record
    |> AttendanceRecord.clock_out_changeset(%{clocked_out_at: at})
    |> Repo.update()
    |> preload_on_success()
  end

  @doc """
  True if both clock-in and clock-out are present (the one rule that decides
  whether the day counts toward payroll).
  """
  @spec valid_day?(AttendanceRecord.t()) :: boolean()
  def valid_day?(%AttendanceRecord{clocked_in_at: %DateTime{}, clocked_out_at: %DateTime{}}),
    do: true

  def valid_day?(%AttendanceRecord{}), do: false

  @doc """
  All attendance records for a given site across the week containing
  `reference_date` (Monday → Sunday). Preloads employee + classification so
  rosters can render pay rates without N+1.
  """
  @spec list_for_week(integer() | nil, Date.t()) :: [AttendanceRecord.t()]
  def list_for_week(site_id, reference_date) do
    {week_start, week_end} = week_bounds(reference_date)

    base =
      from r in AttendanceRecord,
        where: r.date >= ^week_start and r.date <= ^week_end,
        order_by: [asc: r.date, asc: r.clocked_in_at],
        preload: [employee: :classification, site: []]

    base
    |> maybe_filter_site(site_id)
    |> Repo.all()
  end

  @doc """
  Attendance rows for a given site and exact date, optionally scoped to a
  shift. Used by the daily dashboard.
  """
  @spec list_for_day(integer() | nil, Date.t(), shift() | nil) :: [AttendanceRecord.t()]
  def list_for_day(site_id, date, shift \\ nil) do
    query =
      from r in AttendanceRecord,
        where: r.date == ^date,
        order_by: [asc: r.clocked_in_at],
        preload: [employee: :classification, site: []]

    query
    |> maybe_filter_site(site_id)
    |> maybe_filter_shift(shift)
    |> Repo.all()
  end

  @doc """
  General-purpose history query. Filters: `:employee_id`, `:site_id`,
  `:from`, `:to`, `:shift`. Results ordered newest-first.
  """
  def list_history(opts \\ []) do
    query =
      from r in AttendanceRecord,
        order_by: [desc: r.date, desc: r.clocked_in_at],
        preload: [employee: :classification, site: []]

    query
    |> maybe_filter_employee(Keyword.get(opts, :employee_id))
    |> maybe_filter_site(Keyword.get(opts, :site_id))
    |> maybe_filter_shift(Keyword.get(opts, :shift))
    |> maybe_filter_from(Keyword.get(opts, :from))
    |> maybe_filter_to(Keyword.get(opts, :to))
    |> Repo.all()
  end

  @doc """
  Records for `date` that have a clock-in but no clock-out — the dashboard
  uses this to nag about missing clock-outs at end of day.
  """
  def missing_clock_outs(site_id, date) do
    query =
      from r in AttendanceRecord,
        where: r.date == ^date and is_nil(r.clocked_out_at),
        order_by: [asc: r.clocked_in_at],
        preload: [employee: :classification, site: []]

    query
    |> maybe_filter_site(site_id)
    |> Repo.all()
  end

  @doc """
  Looks up a specific (employee, date, shift) attendance row if present.
  """
  def get_for(employee_id, %Date{} = date, shift) do
    Repo.get_by(AttendanceRecord,
      employee_id: employee_id,
      date: date,
      shift: shift
    )
    |> case do
      nil -> nil
      record -> Repo.preload(record, [:employee, :site])
    end
  end

  def get_record!(id) do
    AttendanceRecord
    |> Repo.get!(id)
    |> Repo.preload(employee: :classification, site: [])
  end

  @doc """
  Monday-start, Sunday-end bounds for the week containing `date`.
  """
  @spec week_bounds(Date.t()) :: {Date.t(), Date.t()}
  def week_bounds(%Date{} = date) do
    start = Date.beginning_of_week(date, :monday)
    {start, Date.add(start, 6)}
  end

  # --- private helpers ---------------------------------------------------

  defp normalise_attrs(attrs) when is_map(attrs) do
    attrs
    |> Enum.reduce(%{}, fn {k, v}, acc ->
      Map.put(acc, to_atom_key(k), v)
    end)
  end

  defp to_atom_key(k) when is_atom(k), do: k
  defp to_atom_key(k) when is_binary(k), do: String.to_existing_atom(k)

  defp user_id(nil), do: nil
  defp user_id(%User{id: id}), do: id
  defp user_id(id) when is_integer(id), do: id

  defp maybe_filter_site(query, nil), do: query
  defp maybe_filter_site(query, ""), do: query

  defp maybe_filter_site(query, site_id),
    do: from(r in query, where: r.site_id == ^to_integer(site_id))

  defp maybe_filter_employee(query, nil), do: query
  defp maybe_filter_employee(query, ""), do: query

  defp maybe_filter_employee(query, id),
    do: from(r in query, where: r.employee_id == ^to_integer(id))

  defp maybe_filter_shift(query, nil), do: query
  defp maybe_filter_shift(query, ""), do: query

  defp maybe_filter_shift(query, shift) when is_atom(shift),
    do: from(r in query, where: r.shift == ^shift)

  defp maybe_filter_shift(query, shift) when is_binary(shift),
    do: maybe_filter_shift(query, String.to_existing_atom(shift))

  defp maybe_filter_from(query, nil), do: query
  defp maybe_filter_from(query, ""), do: query
  defp maybe_filter_from(query, %Date{} = d), do: from(r in query, where: r.date >= ^d)

  defp maybe_filter_from(query, d) when is_binary(d) do
    case Date.from_iso8601(d) do
      {:ok, date} -> maybe_filter_from(query, date)
      _ -> query
    end
  end

  defp maybe_filter_to(query, nil), do: query
  defp maybe_filter_to(query, ""), do: query
  defp maybe_filter_to(query, %Date{} = d), do: from(r in query, where: r.date <= ^d)

  defp maybe_filter_to(query, d) when is_binary(d) do
    case Date.from_iso8601(d) do
      {:ok, date} -> maybe_filter_to(query, date)
      _ -> query
    end
  end

  defp to_integer(v) when is_integer(v), do: v
  defp to_integer(v) when is_binary(v), do: String.to_integer(v)

  defp preload_on_success({:ok, record}),
    do: {:ok, Repo.preload(record, employee: :classification, site: [])}

  defp preload_on_success(other), do: other
end
