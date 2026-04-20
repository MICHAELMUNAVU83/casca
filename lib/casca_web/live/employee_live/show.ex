defmodule CascaWeb.EmployeeLive.Show do
  use CascaWeb, :live_view

  alias Casca.Classifications
  alias Casca.Employees
  alias Casca.Sites

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    employee = Employees.get_employee!(id)

    {:ok,
     socket
     |> assign(:classifications, Classifications.list_classifications())
     |> assign(:sites, Sites.list_sites())
     |> assign_employee(employee)
     |> assign(:editing?, false)}
  end

  @impl true
  def handle_params(_params, _url, socket), do: {:noreply, socket}

  @impl true
  def handle_event("edit", _params, socket) do
    {:noreply,
     socket
     |> assign(:editing?, true)
     |> assign(:form, to_form(Employees.change_employee(socket.assigns.employee)))}
  end

  def handle_event("cancel", _params, socket) do
    {:noreply,
     socket
     |> assign(:editing?, false)
     |> assign(:form, to_form(Employees.change_employee(socket.assigns.employee)))}
  end

  def handle_event("validate", %{"employee" => params}, socket) do
    changeset =
      socket.assigns.employee
      |> Employees.change_employee(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(changeset))}
  end

  def handle_event("save", %{"employee" => params}, socket) do
    case Employees.update_employee(socket.assigns.employee, params) do
      {:ok, employee} ->
        {:noreply,
         socket
         |> put_flash(:info, "#{employee.name} updated.")
         |> assign_employee(employee)
         |> assign(:editing?, false)}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  def handle_event("toggle_active", _params, socket) do
    employee = socket.assigns.employee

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
     |> assign_employee(updated)}
  end

  defp assign_employee(socket, employee) do
    socket
    |> assign(:employee, employee)
    |> assign(:page_title, employee.name)
    |> assign(:form, to_form(Employees.change_employee(employee)))
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.header>
      {@employee.name}
      <:subtitle>
        {@employee.classification.name} · {@employee.site.name}
      </:subtitle>
      <:actions>
        <.link navigate={~p"/employees"} class="text-sm font-medium text-zinc-500 hover:text-zinc-700">
          Back to list
        </.link>
        <.button :if={!@editing?} phx-click="edit">Edit</.button>
      </:actions>
    </.header>

    <div :if={!@editing?} class="mt-8 grid grid-cols-1 gap-6 sm:grid-cols-2">
      <.detail_row label="Status">
        <span class={[
          "inline-flex rounded-full px-2 py-0.5 text-xs font-medium",
          @employee.active && "bg-emerald-50 text-emerald-700 ring-1 ring-emerald-200",
          !@employee.active && "bg-zinc-100 text-zinc-600 ring-1 ring-zinc-200"
        ]}>
          {if @employee.active, do: "Active", else: "Inactive"}
        </span>
      </.detail_row>
      <.detail_row label="Employment type">{employment_label(@employee.employment_type)}</.detail_row>
      <.detail_row label="Classification">{@employee.classification.name}</.detail_row>
      <.detail_row label="Site">{@employee.site.name}</.detail_row>
      <.detail_row label="Phone">{@employee.phone || "—"}</.detail_row>
      <.detail_row label="ID number">{@employee.id_number || "—"}</.detail_row>
    </div>

    <div :if={!@editing?} class="mt-10 border-t border-zinc-200 pt-6">
      <.link
        phx-click="toggle_active"
        data-confirm={if @employee.active, do: "Deactivate #{@employee.name}?", else: nil}
        class="text-sm font-medium text-zinc-500 hover:text-zinc-700"
      >
        {if @employee.active, do: "Deactivate employee", else: "Reactivate employee"}
      </.link>
    </div>

    <div :if={@editing?} class="mt-8 rounded-lg border border-zinc-200 bg-white p-6">
      <.simple_form for={@form} id="employee-edit-form" phx-change="validate" phx-submit="save">
        <.input field={@form[:name]} label="Full name" required />
        <.input field={@form[:phone]} label="Phone" placeholder="+2547…" />
        <.input field={@form[:id_number]} label="ID number" />
        <.input
          field={@form[:classification_id]}
          type="select"
          label="Classification"
          options={Enum.map(@classifications, &{&1.name, &1.id})}
          required
        />
        <.input
          field={@form[:site_id]}
          type="select"
          label="Site"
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
          <.button phx-disable-with="Saving…">Save changes</.button>
          <button
            type="button"
            phx-click="cancel"
            class="ml-3 text-sm font-medium text-zinc-500 hover:text-zinc-700"
          >
            Cancel
          </button>
        </:actions>
      </.simple_form>
    </div>
    """
  end

  attr :label, :string, required: true
  slot :inner_block, required: true

  defp detail_row(assigns) do
    ~H"""
    <div>
      <div class="text-xs font-medium uppercase tracking-wide text-zinc-500">{@label}</div>
      <div class="mt-1 text-sm text-zinc-900">{render_slot(@inner_block)}</div>
    </div>
    """
  end

  defp employment_label(:daily), do: "Daily"
  defp employment_label(:contract), do: "Contract"
  defp employment_label(other) when is_binary(other), do: String.capitalize(other)
  defp employment_label(_), do: "—"
end
