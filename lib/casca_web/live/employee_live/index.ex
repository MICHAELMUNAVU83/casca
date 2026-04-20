defmodule CascaWeb.EmployeeLive.Index do
  use CascaWeb, :live_view

  alias Casca.Classifications
  alias Casca.Employees
  alias Casca.Employees.Employee
  alias Casca.Sites

  @status_options [
    {"All", "all"},
    {"Active only", "active"},
    {"Inactive only", "inactive"}
  ]

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Employees")
     |> assign(:classifications, Classifications.list_classifications())
     |> assign(:sites, Sites.list_sites())
     |> assign(:status_options, @status_options)
     |> assign(:filters, default_filters())
     |> load_page()}
  end

  @impl true
  def handle_params(params, _url, socket) do
    {:noreply, apply_action(socket, socket.assigns.live_action, params)}
  end

  defp apply_action(socket, :new, _params) do
    employee = %Employee{active: true, employment_type: :daily}

    socket
    |> assign(:page_title, "New employee")
    |> assign(:employee, employee)
    |> assign(:form, to_form(Employees.change_employee(employee)))
  end

  defp apply_action(socket, :index, _params) do
    socket
    |> assign(:page_title, "Employees")
    |> assign(:employee, nil)
    |> assign(:form, nil)
  end

  @impl true
  def handle_event("filter", %{"filters" => params}, socket) do
    filters = %{
      search: Map.get(params, "search", ""),
      classification_id: Map.get(params, "classification_id", ""),
      site_id: Map.get(params, "site_id", ""),
      status: Map.get(params, "status", "all"),
      page: 1
    }

    {:noreply,
     socket
     |> assign(:filters, filters)
     |> load_page()}
  end

  def handle_event("clear_filters", _params, socket) do
    {:noreply,
     socket
     |> assign(:filters, default_filters())
     |> load_page()}
  end

  def handle_event("goto_page", %{"page" => page}, socket) do
    page_int = page |> to_string() |> String.to_integer()
    filters = Map.put(socket.assigns.filters, :page, page_int)

    {:noreply,
     socket
     |> assign(:filters, filters)
     |> load_page()}
  end

  def handle_event("validate", %{"employee" => params}, socket) do
    changeset =
      socket.assigns.employee
      |> Employees.change_employee(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(changeset))}
  end

  def handle_event("save", %{"employee" => params}, socket) do
    case Employees.create_employee(params) do
      {:ok, employee} ->
        {:noreply,
         socket
         |> put_flash(:info, "#{employee.name} added.")
         |> load_page()
         |> push_patch(to: ~p"/employees")}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  def handle_event("toggle_active", %{"id" => id}, socket) do
    employee = Employees.get_employee!(id)

    {:ok, updated} =
      if employee.active,
        do: Employees.deactivate_employee(employee),
        else: Employees.reactivate_employee(employee)

    flash =
      if updated.active,
        do: "#{updated.name} reactivated.",
        else: "#{updated.name} deactivated."

    {:noreply,
     socket
     |> put_flash(:info, flash)
     |> load_page()}
  end

  defp default_filters do
    %{search: "", classification_id: "", site_id: "", status: "all", page: 1}
  end

  defp load_page(socket) do
    filters = socket.assigns.filters

    page =
      Employees.list_employees(
        search: filters.search,
        classification_id: filters.classification_id,
        site_id: filters.site_id,
        active: status_to_atom(filters.status),
        page: filters.page
      )

    assign(socket, :page, page)
  end

  defp status_to_atom("active"), do: :active
  defp status_to_atom("inactive"), do: :inactive
  defp status_to_atom(_), do: :all

  @impl true
  def render(assigns) do
    ~H"""
    <.header>
      Employees
      <:subtitle>Construction workers on the books. Deactivate instead of deleting to keep history intact.</:subtitle>
      <:actions>
        <.link patch={~p"/employees/new"}>
          <.button>New employee</.button>
        </.link>
      </:actions>
    </.header>

    <.form
      for={%{}}
      as={:filters}
      phx-change="filter"
      phx-submit="filter"
      class="mt-8 grid grid-cols-1 gap-4 rounded-lg border border-zinc-200 bg-white p-4 sm:grid-cols-2 lg:grid-cols-5"
    >
      <label class="text-sm">
        <span class="mb-1 block font-medium text-zinc-700">Search</span>
        <input
          type="text"
          name="filters[search]"
          value={@filters.search}
          placeholder="Name, phone, or ID"
          phx-debounce="300"
          class="block w-full rounded-md border-zinc-300 text-sm shadow-sm focus:border-zinc-500 focus:ring-zinc-500"
        />
      </label>

      <label class="text-sm">
        <span class="mb-1 block font-medium text-zinc-700">Classification</span>
        <select
          name="filters[classification_id]"
          class="block w-full rounded-md border-zinc-300 text-sm shadow-sm focus:border-zinc-500 focus:ring-zinc-500"
        >
          <option value="">All classifications</option>
          <option
            :for={c <- @classifications}
            value={c.id}
            selected={to_string(c.id) == @filters.classification_id}
          >
            {c.name}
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
        <span class="mb-1 block font-medium text-zinc-700">Status</span>
        <select
          name="filters[status]"
          class="block w-full rounded-md border-zinc-300 text-sm shadow-sm focus:border-zinc-500 focus:ring-zinc-500"
        >
          <option :for={{label, value} <- @status_options} value={value} selected={value == @filters.status}>
            {label}
          </option>
        </select>
      </label>

      <div class="flex items-end">
        <button
          type="button"
          phx-click="clear_filters"
          class="text-sm font-medium text-zinc-500 hover:text-zinc-700"
        >
          Clear filters
        </button>
      </div>
    </.form>

    <div :if={@page.total_count == 0} class="mt-12 rounded-lg border border-dashed border-zinc-300 p-10 text-center">
      <p class="text-sm text-zinc-600">No employees match those filters.</p>
      <p class="mt-1 text-xs text-zinc-500">Adjust the filters above, or add a new employee.</p>
    </div>

    <div :if={@page.total_count > 0} class="mt-8 overflow-hidden rounded-lg border border-zinc-200 bg-white">
      <table class="min-w-full divide-y divide-zinc-200 text-sm">
        <thead class="bg-zinc-50 text-left text-xs font-medium uppercase tracking-wide text-zinc-500">
          <tr>
            <th class="px-6 py-3">Name</th>
            <th class="px-6 py-3">Classification</th>
            <th class="px-6 py-3">Site</th>
            <th class="px-6 py-3">Type</th>
            <th class="px-6 py-3">Status</th>
            <th class="px-6 py-3 text-right">Actions</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-zinc-100">
          <tr :for={employee <- @page.entries} id={"employee-#{employee.id}"}>
            <td class="px-6 py-4">
              <.link navigate={~p"/employees/#{employee.id}"} class="font-medium text-zinc-900 hover:text-zinc-700">
                {employee.name}
              </.link>
              <div :if={employee.phone} class="text-xs text-zinc-500">{employee.phone}</div>
            </td>
            <td class="px-6 py-4 text-zinc-700">{employee.classification.name}</td>
            <td class="px-6 py-4 text-zinc-700">{employee.site.name}</td>
            <td class="px-6 py-4 text-zinc-700">{employment_label(employee.employment_type)}</td>
            <td class="px-6 py-4">
              <span class={[
                "inline-flex rounded-full px-2 py-0.5 text-xs font-medium",
                employee.active && "bg-emerald-50 text-emerald-700 ring-1 ring-emerald-200",
                !employee.active && "bg-zinc-100 text-zinc-600 ring-1 ring-zinc-200"
              ]}>
                {if employee.active, do: "Active", else: "Inactive"}
              </span>
            </td>
            <td class="px-6 py-4 text-right space-x-3">
              <.link navigate={~p"/employees/#{employee.id}"} class="text-sm font-semibold text-zinc-900 hover:text-zinc-700">
                View
              </.link>
              <.link
                phx-click={JS.push("toggle_active", value: %{id: employee.id})}
                data-confirm={if employee.active, do: "Deactivate #{employee.name}?", else: nil}
                class="text-sm font-medium text-zinc-500 hover:text-zinc-700"
              >
                {if employee.active, do: "Deactivate", else: "Reactivate"}
              </.link>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <div :if={@page.total_pages > 1} class="mt-6 flex items-center justify-between text-sm text-zinc-600">
      <span>
        Page {@page.page} of {@page.total_pages} · {@page.total_count} employees
      </span>
      <div class="flex gap-2">
        <button
          phx-click="goto_page"
          phx-value-page={@page.page - 1}
          disabled={@page.page <= 1}
          class="rounded-md border border-zinc-300 px-3 py-1 font-medium text-zinc-700 hover:bg-zinc-50 disabled:cursor-not-allowed disabled:opacity-50"
        >
          Previous
        </button>
        <button
          phx-click="goto_page"
          phx-value-page={@page.page + 1}
          disabled={@page.page >= @page.total_pages}
          class="rounded-md border border-zinc-300 px-3 py-1 font-medium text-zinc-700 hover:bg-zinc-50 disabled:cursor-not-allowed disabled:opacity-50"
        >
          Next
        </button>
      </div>
    </div>

    <.modal :if={@live_action == :new} id="employee-modal" show on_cancel={JS.patch(~p"/employees")}>
      <.header>
        {@page_title}
        <:subtitle>Add a worker and assign them to a classification and site.</:subtitle>
      </.header>

      <.simple_form for={@form} id="employee-form" phx-change="validate" phx-submit="save">
        <.input field={@form[:name]} label="Full name" required />
        <.input field={@form[:phone]} label="Phone" placeholder="+2547…" />
        <.input field={@form[:id_number]} label="ID number" />
        <.input
          field={@form[:classification_id]}
          type="select"
          label="Classification"
          prompt="Select classification"
          options={Enum.map(@classifications, &{&1.name, &1.id})}
          required
        />
        <.input
          field={@form[:site_id]}
          type="select"
          label="Site"
          prompt="Select site"
          options={Enum.map(@sites, &{&1.name, &1.id})}
          required
        />
        <.input
          field={@form[:employment_type]}
          type="select"
          label="Employment type"
          options={[{"Daily", "daily"}, {"Contract", "contract"}]}
          required
        />
        <.input field={@form[:active]} type="checkbox" label="Active" />
        <:actions>
          <.button phx-disable-with="Saving…">Save employee</.button>
        </:actions>
      </.simple_form>
    </.modal>
    """
  end

  defp employment_label(:daily), do: "Daily"
  defp employment_label(:contract), do: "Contract"
  defp employment_label(other) when is_binary(other), do: String.capitalize(other)
  defp employment_label(_), do: "—"
end
