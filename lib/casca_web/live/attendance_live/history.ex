defmodule CascaWeb.AttendanceLive.History do
  @moduledoc """
  Attendance history — filterable by employee, site, and date range.
  """

  use CascaWeb, :live_view

  alias Casca.Attendance
  alias Casca.Employees
  alias Casca.Sites

  @shift_options [{"All shifts", ""}, {"Day shift", "day"}, {"Night shift", "night"}]

  @impl true
  def mount(_params, _session, socket) do
    today = Date.utc_today()
    from_default = Date.add(today, -13)

    {:ok,
     socket
     |> assign(:page_title, "Attendance history")
     |> assign(:sites, Sites.list_sites())
     |> assign(:employees, active_employees())
     |> assign(:shift_options, @shift_options)
     |> assign(:filters, %{
       employee_id: "",
       site_id: "",
       shift: "",
       from: from_default,
       to: today
     })
     |> load_records()}
  end

  @impl true
  def handle_event("filter", %{"filters" => params}, socket) do
    filters = %{
      employee_id: Map.get(params, "employee_id", ""),
      site_id: Map.get(params, "site_id", ""),
      shift: Map.get(params, "shift", ""),
      from: parse_date(Map.get(params, "from"), socket.assigns.filters.from),
      to: parse_date(Map.get(params, "to"), socket.assigns.filters.to)
    }

    {:noreply, socket |> assign(:filters, filters) |> load_records()}
  end

  def handle_event("clear", _params, socket) do
    today = Date.utc_today()

    filters = %{
      employee_id: "",
      site_id: "",
      shift: "",
      from: Date.add(today, -13),
      to: today
    }

    {:noreply, socket |> assign(:filters, filters) |> load_records()}
  end

  defp active_employees do
    Employees.list_employees(active: :active, page_size: 500).entries
  end

  defp load_records(socket) do
    f = socket.assigns.filters

    records =
      Attendance.list_history(
        employee_id: f.employee_id,
        site_id: f.site_id,
        shift: f.shift,
        from: f.from,
        to: f.to
      )

    missing =
      Enum.count(records, fn r -> not Attendance.valid_day?(r) end)

    valid = length(records) - missing

    socket
    |> assign(:records, records)
    |> assign(:valid_count, valid)
    |> assign(:missing_count, missing)
  end

  defp parse_date(nil, fallback), do: fallback
  defp parse_date("", fallback), do: fallback

  defp parse_date(iso, fallback) when is_binary(iso) do
    case Date.from_iso8601(iso) do
      {:ok, d} -> d
      _ -> fallback
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.header>
      Attendance history
      <:subtitle>Past clock-in/out records. Days without a clock-out do not count toward pay.</:subtitle>
      <:actions>
        <.link navigate={~p"/attendance"} class="text-sm font-medium text-zinc-500 hover:text-zinc-700">
          Back to dashboard
        </.link>
      </:actions>
    </.header>

    <.form
      for={%{}}
      as={:filters}
      phx-change="filter"
      phx-submit="filter"
      class="mt-8 grid grid-cols-1 gap-4 rounded-lg border border-zinc-200 bg-white p-4 sm:grid-cols-2 lg:grid-cols-6"
    >
      <label class="text-sm">
        <span class="mb-1 block font-medium text-zinc-700">Employee</span>
        <select
          name="filters[employee_id]"
          class="block w-full rounded-md border-zinc-300 text-sm shadow-sm focus:border-zinc-500 focus:ring-zinc-500"
        >
          <option value="">All employees</option>
          <option
            :for={e <- @employees}
            value={e.id}
            selected={to_string(e.id) == @filters.employee_id}
          >
            {e.name}
          </option>
        </select>
      </label>

      <label class="text-sm">
        <span class="mb-1 block font-medium text-zinc-700">Site</span>
        <select
          name="filters[site_id]"
          class="block w-full rounded-md border-zinc-300 text-sm shadow-sm focus:border-zinc-500 focus:ring-zinc-500"
        >
          <option value="">All sites</option>
          <option :for={s <- @sites} value={s.id} selected={to_string(s.id) == @filters.site_id}>
            {s.name}
          </option>
        </select>
      </label>

      <label class="text-sm">
        <span class="mb-1 block font-medium text-zinc-700">Shift</span>
        <select
          name="filters[shift]"
          class="block w-full rounded-md border-zinc-300 text-sm shadow-sm focus:border-zinc-500 focus:ring-zinc-500"
        >
          <option :for={{label, value} <- @shift_options} value={value} selected={value == @filters.shift}>
            {label}
          </option>
        </select>
      </label>

      <label class="text-sm">
        <span class="mb-1 block font-medium text-zinc-700">From</span>
        <input
          type="date"
          name="filters[from]"
          value={Date.to_iso8601(@filters.from)}
          class="block w-full rounded-md border-zinc-300 text-sm shadow-sm focus:border-zinc-500 focus:ring-zinc-500"
        />
      </label>

      <label class="text-sm">
        <span class="mb-1 block font-medium text-zinc-700">To</span>
        <input
          type="date"
          name="filters[to]"
          value={Date.to_iso8601(@filters.to)}
          class="block w-full rounded-md border-zinc-300 text-sm shadow-sm focus:border-zinc-500 focus:ring-zinc-500"
        />
      </label>

      <div class="flex items-end">
        <button
          type="button"
          phx-click="clear"
          class="text-sm font-medium text-zinc-500 hover:text-zinc-700"
        >
          Reset
        </button>
      </div>
    </.form>

    <div class="mt-6 flex flex-wrap gap-4 text-sm text-zinc-600">
      <span>
        <strong class="text-zinc-900">{length(@records)}</strong> records
      </span>
      <span>
        <strong class="text-emerald-700">{@valid_count}</strong> valid (pay-eligible)
      </span>
      <span>
        <strong class="text-amber-700">{@missing_count}</strong> missing clock-out
      </span>
    </div>

    <div :if={@records == []} class="mt-10 rounded-lg border border-dashed border-zinc-300 p-10 text-center">
      <p class="text-sm text-zinc-600">No attendance records in this range.</p>
    </div>

    <div :if={@records != []} class="mt-8 overflow-hidden rounded-lg border border-zinc-200 bg-white">
      <table class="min-w-full divide-y divide-zinc-200 text-sm">
        <thead class="bg-zinc-50 text-left text-xs font-medium uppercase tracking-wide text-zinc-500">
          <tr>
            <th class="px-6 py-3">Date</th>
            <th class="px-6 py-3">Employee</th>
            <th class="px-6 py-3">Site</th>
            <th class="px-6 py-3">Shift</th>
            <th class="px-6 py-3">In</th>
            <th class="px-6 py-3">Out</th>
            <th class="px-6 py-3">Status</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-zinc-100">
          <tr :for={r <- @records} id={"record-#{r.id}"}>
            <td class="px-6 py-4 text-zinc-700">{Calendar.strftime(r.date, "%Y-%m-%d")}</td>
            <td class="px-6 py-4 font-medium text-zinc-900">{r.employee.name}</td>
            <td class="px-6 py-4 text-zinc-700">{r.site.name}</td>
            <td class="px-6 py-4 text-zinc-700">{shift_label(r.shift)}</td>
            <td class="px-6 py-4 text-zinc-700">{format_time(r.clocked_in_at)}</td>
            <td class="px-6 py-4 text-zinc-700">{format_time(r.clocked_out_at)}</td>
            <td class="px-6 py-4">
              <span
                :if={Casca.Attendance.valid_day?(r)}
                class="inline-flex rounded-full bg-emerald-50 px-2 py-0.5 text-xs font-medium text-emerald-700 ring-1 ring-emerald-200"
              >
                Valid
              </span>
              <span
                :if={not Casca.Attendance.valid_day?(r)}
                class="inline-flex rounded-full bg-amber-50 px-2 py-0.5 text-xs font-medium text-amber-700 ring-1 ring-amber-200"
              >
                Missing clock-out
              </span>
            </td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  defp format_time(%DateTime{} = dt), do: Calendar.strftime(dt, "%H:%M")
  defp format_time(_), do: "—"

  defp shift_label(:day), do: "Day"
  defp shift_label(:night), do: "Night"
  defp shift_label(other), do: to_string(other)
end
