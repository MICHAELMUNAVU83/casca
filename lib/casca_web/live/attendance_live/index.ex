defmodule CascaWeb.AttendanceLive.Index do
  @moduledoc """
  Daily attendance dashboard — site managers clock employees in/out here.
  """

  use CascaWeb, :live_view

  alias Casca.Attendance
  alias Casca.Employees
  alias Casca.Sites

  @shift_options [{"Day shift", "day"}, {"Night shift", "night"}]

  @impl true
  def mount(_params, _session, socket) do
    sites = Sites.list_sites(active_only: true)
    selected_site_id = sites |> List.first() |> case do
      nil -> ""
      site -> to_string(site.id)
    end

    {:ok,
     socket
     |> assign(:page_title, "Attendance")
     |> assign(:sites, sites)
     |> assign(:shift_options, @shift_options)
     |> assign(:date, Date.utc_today())
     |> assign(:shift, :day)
     |> assign(:site_id, selected_site_id)
     |> load_roster()}
  end

  @impl true
  def handle_event("set_date", %{"date" => date}, socket) do
    case Date.from_iso8601(date) do
      {:ok, parsed} -> {:noreply, socket |> assign(:date, parsed) |> load_roster()}
      _ -> {:noreply, socket}
    end
  end

  def handle_event("set_shift", %{"shift" => shift}, socket) do
    shift_atom = if shift == "night", do: :night, else: :day
    {:noreply, socket |> assign(:shift, shift_atom) |> load_roster()}
  end

  def handle_event("set_site", %{"site_id" => site_id}, socket) do
    {:noreply, socket |> assign(:site_id, site_id) |> load_roster()}
  end

  def handle_event("clock_in", %{"employee_id" => employee_id}, socket) do
    employee = Employees.get_employee!(employee_id)

    case Attendance.clock_in(
           employee,
           %{date: socket.assigns.date, shift: socket.assigns.shift},
           socket.assigns.current_user
         ) do
      {:ok, _record} ->
        {:noreply,
         socket
         |> put_flash(:info, "#{employee.name} clocked in.")
         |> load_roster()}

      {:error, changeset} ->
        {:noreply,
         socket
         |> put_flash(:error, error_flash(changeset, employee))
         |> load_roster()}
    end
  end

  def handle_event("clock_out", %{"record_id" => record_id}, socket) do
    record = Attendance.get_record!(record_id)

    case Attendance.clock_out(record) do
      {:ok, updated} ->
        {:noreply,
         socket
         |> put_flash(:info, "#{updated.employee.name} clocked out.")
         |> load_roster()}

      {:error, changeset} ->
        {:noreply,
         socket
         |> put_flash(:error, error_flash(changeset, record.employee))
         |> load_roster()}
    end
  end

  defp load_roster(socket) do
    site_id = parse_site(socket.assigns.site_id)
    date = socket.assigns.date
    shift = socket.assigns.shift

    employees =
      if site_id do
        Employees.list_employees(site_id: site_id, active: :active, page_size: 500).entries
      else
        []
      end

    records = Attendance.list_for_day(site_id, date, shift)
    record_by_employee = Map.new(records, fn r -> {r.employee_id, r} end)

    rows =
      Enum.map(employees, fn emp ->
        %{employee: emp, record: Map.get(record_by_employee, emp.id)}
      end)

    missing_today = Attendance.missing_clock_outs(site_id, Date.utc_today())

    socket
    |> assign(:rows, rows)
    |> assign(:missing_today_count, length(missing_today))
    |> assign(:missing_today, missing_today)
  end

  defp parse_site(""), do: nil
  defp parse_site(nil), do: nil
  defp parse_site(id) when is_binary(id), do: String.to_integer(id)
  defp parse_site(id) when is_integer(id), do: id

  defp error_flash(%Ecto.Changeset{errors: errors}, employee) do
    case errors do
      [{_, {msg, _}} | _] -> "#{employee.name}: #{msg}"
      _ -> "Could not save clock event for #{employee.name}."
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.header>
      Attendance
      <:subtitle>
        Clock workers in and out. A day only counts toward pay when both clock-in and clock-out are recorded.
      </:subtitle>
      <:actions>
        <.link navigate={~p"/attendance/history"} class="text-sm font-medium text-zinc-500 hover:text-zinc-700">
          View history
        </.link>
      </:actions>
    </.header>

    <div
      :if={@missing_today_count > 0}
      class="mt-6 rounded-lg border border-amber-200 bg-amber-50 p-4 text-sm text-amber-900"
    >
      <p class="font-medium">
        {@missing_today_count} {pluralise(@missing_today_count, "worker", "workers")} on site today still {pluralise(@missing_today_count, "hasn't", "haven't")} clocked out.
      </p>
      <ul class="mt-2 list-disc pl-5 text-amber-800">
        <li :for={r <- @missing_today}>
          {r.employee.name} — clocked in at {format_time(r.clocked_in_at)}
        </li>
      </ul>
    </div>

    <div class="mt-8 grid grid-cols-1 gap-4 rounded-lg border border-zinc-200 bg-white p-4 sm:grid-cols-3">
      <label class="text-sm">
        <span class="mb-1 block font-medium text-zinc-700">Site</span>
        <select
          phx-change="set_site"
          name="site_id"
          class="block w-full rounded-md border-zinc-300 text-sm shadow-sm focus:border-zinc-500 focus:ring-zinc-500"
        >
          <option value="">— Select site —</option>
          <option :for={s <- @sites} value={s.id} selected={to_string(s.id) == @site_id}>
            {s.name}
          </option>
        </select>
      </label>

      <label class="text-sm">
        <span class="mb-1 block font-medium text-zinc-700">Date</span>
        <input
          type="date"
          phx-change="set_date"
          name="date"
          value={Date.to_iso8601(@date)}
          class="block w-full rounded-md border-zinc-300 text-sm shadow-sm focus:border-zinc-500 focus:ring-zinc-500"
        />
      </label>

      <div class="text-sm">
        <span class="mb-1 block font-medium text-zinc-700">Shift</span>
        <div class="inline-flex rounded-md border border-zinc-300 bg-white p-0.5 text-sm">
          <button
            type="button"
            phx-click="set_shift"
            phx-value-shift="day"
            class={[
              "rounded px-3 py-1.5 font-medium",
              @shift == :day && "bg-zinc-900 text-white",
              @shift != :day && "text-zinc-700 hover:bg-zinc-100"
            ]}
          >
            Day
          </button>
          <button
            type="button"
            phx-click="set_shift"
            phx-value-shift="night"
            class={[
              "rounded px-3 py-1.5 font-medium",
              @shift == :night && "bg-zinc-900 text-white",
              @shift != :night && "text-zinc-700 hover:bg-zinc-100"
            ]}
          >
            Night
          </button>
        </div>
      </div>
    </div>

    <div :if={@site_id == ""} class="mt-12 rounded-lg border border-dashed border-zinc-300 p-10 text-center">
      <p class="text-sm text-zinc-600">Select a site to load its roster.</p>
    </div>

    <div
      :if={@site_id != "" and @rows == []}
      class="mt-12 rounded-lg border border-dashed border-zinc-300 p-10 text-center"
    >
      <p class="text-sm text-zinc-600">No active employees assigned to this site.</p>
      <p class="mt-1 text-xs text-zinc-500">Add or reassign employees from the Employees screen.</p>
    </div>

    <div :if={@site_id != "" and @rows != []} class="mt-8 overflow-hidden rounded-lg border border-zinc-200 bg-white">
      <table class="min-w-full divide-y divide-zinc-200 text-sm">
        <thead class="bg-zinc-50 text-left text-xs font-medium uppercase tracking-wide text-zinc-500">
          <tr>
            <th class="px-6 py-3">Employee</th>
            <th class="px-6 py-3">Classification</th>
            <th class="px-6 py-3">Clocked in</th>
            <th class="px-6 py-3">Clocked out</th>
            <th class="px-6 py-3">Status</th>
            <th class="px-6 py-3 text-right">Actions</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-zinc-100">
          <tr :for={%{employee: emp, record: record} <- @rows} id={"roster-#{emp.id}"}>
            <td class="px-6 py-4 font-medium text-zinc-900">{emp.name}</td>
            <td class="px-6 py-4 text-zinc-700">{emp.classification.name}</td>
            <td class="px-6 py-4 text-zinc-700">
              {record && format_time(record.clocked_in_at) || "—"}
            </td>
            <td class="px-6 py-4 text-zinc-700">
              {record && record.clocked_out_at && format_time(record.clocked_out_at) || "—"}
            </td>
            <td class="px-6 py-4">
              <.status_badge record={record} />
            </td>
            <td class="px-6 py-4 text-right">
              <button
                :if={record == nil}
                phx-click="clock_in"
                phx-value-employee_id={emp.id}
                class="rounded-md bg-zinc-900 px-3 py-1.5 text-xs font-semibold text-white shadow-sm hover:bg-zinc-800"
              >
                Clock in
              </button>
              <button
                :if={record != nil and record.clocked_out_at == nil}
                phx-click="clock_out"
                phx-value-record_id={record.id}
                class="rounded-md border border-zinc-300 bg-white px-3 py-1.5 text-xs font-semibold text-zinc-800 shadow-sm hover:bg-zinc-50"
              >
                Clock out
              </button>
              <span
                :if={record != nil and record.clocked_out_at != nil}
                class="text-xs text-zinc-500"
              >
                Complete
              </span>
            </td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  attr :record, :any, required: true

  defp status_badge(%{record: nil} = assigns) do
    ~H"""
    <span class="inline-flex rounded-full bg-zinc-100 px-2 py-0.5 text-xs font-medium text-zinc-600 ring-1 ring-zinc-200">
      Absent
    </span>
    """
  end

  defp status_badge(%{record: %{clocked_out_at: nil}} = assigns) do
    ~H"""
    <span class="inline-flex rounded-full bg-amber-50 px-2 py-0.5 text-xs font-medium text-amber-700 ring-1 ring-amber-200">
      Clocked in
    </span>
    """
  end

  defp status_badge(assigns) do
    ~H"""
    <span class="inline-flex rounded-full bg-emerald-50 px-2 py-0.5 text-xs font-medium text-emerald-700 ring-1 ring-emerald-200">
      Clocked out
    </span>
    """
  end

  defp format_time(%DateTime{} = dt) do
    dt
    |> DateTime.shift_zone!("Etc/UTC")
    |> Calendar.strftime("%H:%M")
  end

  defp format_time(_), do: "—"

  defp pluralise(1, singular, _plural), do: singular
  defp pluralise(_, _singular, plural), do: plural
end
