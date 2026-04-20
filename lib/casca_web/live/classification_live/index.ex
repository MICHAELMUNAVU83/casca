defmodule CascaWeb.ClassificationLive.Index do
  use CascaWeb, :live_view

  alias Casca.Classifications
  alias Casca.Classifications.Classification

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:editing_id, nil)
     |> assign(:editing_form, nil)
     |> load_classifications()}
  end

  @impl true
  def handle_params(params, _url, socket) do
    {:noreply, apply_action(socket, socket.assigns.live_action, params)}
  end

  defp apply_action(socket, :new, _params) do
    classification = %Classification{}

    socket
    |> assign(:page_title, "New classification")
    |> assign(:classification, classification)
    |> assign(:form, to_form(Classifications.change_classification(classification)))
  end

  defp apply_action(socket, :index, _params) do
    socket
    |> assign(:page_title, "Classifications")
    |> assign(:classification, nil)
    |> assign(:form, nil)
  end

  @impl true
  def handle_event("validate", %{"classification" => params}, socket) do
    changeset =
      socket.assigns.classification
      |> Classifications.change_classification(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(changeset))}
  end

  def handle_event("save", %{"classification" => params}, socket) do
    case Classifications.create_classification(params) do
      {:ok, _classification} ->
        {:noreply,
         socket
         |> put_flash(:info, "Classification created.")
         |> load_classifications()
         |> push_patch(to: ~p"/classifications")}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  def handle_event("edit_rate", %{"id" => id}, socket) do
    classification = Classifications.get_classification!(id)

    {:noreply,
     socket
     |> assign(:editing_id, classification.id)
     |> assign(
       :editing_form,
       to_form(Classifications.change_daily_rate(classification))
     )}
  end

  def handle_event("cancel_edit", _params, socket) do
    {:noreply, assign(socket, editing_id: nil, editing_form: nil)}
  end

  def handle_event("save_rate", %{"classification" => params}, socket) do
    classification = Classifications.get_classification!(socket.assigns.editing_id)

    case Classifications.update_daily_rate(classification, params) do
      {:ok, _updated} ->
        {:noreply,
         socket
         |> put_flash(:info, "Rate updated.")
         |> assign(editing_id: nil, editing_form: nil)
         |> load_classifications()}

      {:error, changeset} ->
        {:noreply, assign(socket, :editing_form, to_form(changeset))}
    end
  end

  defp load_classifications(socket) do
    assign(socket, :classifications, Classifications.list_classifications())
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.header>
      Classifications
      <:subtitle>Trades and roles. The daily rate feeds payroll for daily-paid employees.</:subtitle>
      <:actions>
        <.link patch={~p"/classifications/new"}>
          <.button>New classification</.button>
        </.link>
      </:actions>
    </.header>

    <div :if={@classifications == []} class="mt-12 rounded-lg border border-dashed border-zinc-300 p-10 text-center">
      <p class="text-sm text-zinc-600">No classifications yet.</p>
      <p class="mt-1 text-xs text-zinc-500">Add a trade (e.g. Mason, Welder) and its daily rate.</p>
    </div>

    <div :if={@classifications != []} class="mt-10 overflow-hidden rounded-lg border border-zinc-200 bg-white">
      <table class="min-w-full divide-y divide-zinc-200 text-sm">
        <thead class="bg-zinc-50 text-left text-xs font-medium uppercase tracking-wide text-zinc-500">
          <tr>
            <th class="px-6 py-3">Name</th>
            <th class="px-6 py-3">Daily rate (KSh)</th>
            <th class="px-6 py-3 text-right">Actions</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-zinc-100">
          <tr :for={classification <- @classifications} id={"classification-#{classification.id}"}>
            <td class="px-6 py-4 font-medium text-zinc-900">{classification.name}</td>
            <td class="px-6 py-4 text-zinc-700">
              <%= if @editing_id == classification.id do %>
                <.form
                  for={@editing_form}
                  id={"rate-form-#{classification.id}"}
                  phx-submit="save_rate"
                  class="flex items-center gap-2"
                >
                  <.input
                    field={@editing_form[:daily_rate]}
                    type="number"
                    step="0.01"
                    min="0"
                    required
                  />
                  <.button type="submit" class="!py-1 !px-2">Save</.button>
                  <button
                    type="button"
                    phx-click="cancel_edit"
                    class="text-xs font-medium text-zinc-500 hover:text-zinc-700"
                  >
                    Cancel
                  </button>
                </.form>
              <% else %>
                {format_rate(classification.daily_rate)}
              <% end %>
            </td>
            <td class="px-6 py-4 text-right">
              <.link
                :if={@editing_id != classification.id}
                phx-click={JS.push("edit_rate", value: %{id: classification.id})}
                class="text-sm font-semibold text-zinc-900 hover:text-zinc-700"
              >
                Edit rate
              </.link>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <.modal
      :if={@live_action == :new}
      id="classification-modal"
      show
      on_cancel={JS.patch(~p"/classifications")}
    >
      <.header>
        {@page_title}
        <:subtitle>Daily rates apply to employees on this classification.</:subtitle>
      </.header>

      <.simple_form for={@form} id="classification-form" phx-change="validate" phx-submit="save">
        <.input field={@form[:name]} label="Name" required />
        <.input field={@form[:daily_rate]} type="number" step="0.01" min="0" label="Daily rate (KSh)" required />
        <:actions>
          <.button phx-disable-with="Saving…">Save classification</.button>
        </:actions>
      </.simple_form>
    </.modal>
    """
  end

  defp format_rate(nil), do: "—"

  defp format_rate(%Decimal{} = rate) do
    rate
    |> Decimal.round(2)
    |> Decimal.to_string(:normal)
  end

  defp format_rate(rate), do: to_string(rate)
end
