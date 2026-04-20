defmodule CascaWeb.SiteLive.Index do
  use CascaWeb, :live_view

  alias Casca.Sites
  alias Casca.Sites.Site

  @impl true
  def mount(_params, _session, socket) do
    sites = Sites.list_sites()

    {:ok,
     socket
     |> assign(:any_sites?, sites != [])
     |> stream(:sites, sites)}
  end

  @impl true
  def handle_params(params, _url, socket) do
    {:noreply, apply_action(socket, socket.assigns.live_action, params)}
  end

  defp apply_action(socket, :new, _params) do
    site = %Site{active: true}

    socket
    |> assign(:page_title, "New site")
    |> assign(:site, site)
    |> assign(:form, to_form(Sites.change_site(site)))
  end

  defp apply_action(socket, :edit, %{"id" => id}) do
    site = Sites.get_site!(id)

    socket
    |> assign(:page_title, "Edit site")
    |> assign(:site, site)
    |> assign(:form, to_form(Sites.change_site(site)))
  end

  defp apply_action(socket, :index, _params) do
    socket
    |> assign(:page_title, "Sites")
    |> assign(:site, nil)
    |> assign(:form, nil)
  end

  @impl true
  def handle_event("validate", %{"site" => params}, socket) do
    changeset =
      socket.assigns.site
      |> Sites.change_site(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(changeset))}
  end

  def handle_event("save", %{"site" => params}, socket) do
    save_site(socket, socket.assigns.live_action, params)
  end

  def handle_event("toggle_active", %{"id" => id}, socket) do
    site = Sites.get_site!(id)

    {:ok, updated} =
      if site.active, do: Sites.deactivate_site(site), else: Sites.reactivate_site(site)

    flash =
      if updated.active,
        do: "#{updated.name} is active again.",
        else: "#{updated.name} has been deactivated."

    {:noreply,
     socket
     |> put_flash(:info, flash)
     |> stream_insert(:sites, updated)}
  end

  defp save_site(socket, :new, params) do
    case Sites.create_site(params) do
      {:ok, site} ->
        {:noreply,
         socket
         |> put_flash(:info, "Site created.")
         |> assign(:any_sites?, true)
         |> stream_insert(:sites, site)
         |> push_patch(to: ~p"/sites")}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  defp save_site(socket, :edit, params) do
    case Sites.update_site(socket.assigns.site, params) do
      {:ok, site} ->
        {:noreply,
         socket
         |> put_flash(:info, "Site updated.")
         |> stream_insert(:sites, site)
         |> push_patch(to: ~p"/sites")}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.header>
      Sites
      <:subtitle>Active and historical work sites employees can be assigned to.</:subtitle>
      <:actions>
        <.link patch={~p"/sites/new"}>
          <.button>New site</.button>
        </.link>
      </:actions>
    </.header>

    <.table
      :if={@any_sites?}
      id="sites"
      rows={@streams.sites}
      row_click={fn {_id, site} -> JS.patch(~p"/sites/#{site.id}/edit") end}
    >
      <:col :let={{_id, site}} label="Name">{site.name}</:col>
      <:col :let={{_id, site}} label="Location">{site.location || "—"}</:col>
      <:col :let={{_id, site}} label="Status">
        <span class={[
          "inline-flex rounded-full px-2 py-0.5 text-xs font-medium",
          site.active && "bg-emerald-50 text-emerald-700 ring-1 ring-emerald-200",
          !site.active && "bg-zinc-100 text-zinc-600 ring-1 ring-zinc-200"
        ]}>
          {if site.active, do: "Active", else: "Inactive"}
        </span>
      </:col>
      <:action :let={{_id, site}}>
        <.link patch={~p"/sites/#{site.id}/edit"}>Edit</.link>
      </:action>
      <:action :let={{_id, site}}>
        <.link
          phx-click={JS.push("toggle_active", value: %{id: site.id})}
          data-confirm={if site.active, do: "Deactivate #{site.name}?", else: nil}
        >
          {if site.active, do: "Deactivate", else: "Reactivate"}
        </.link>
      </:action>
    </.table>

    <div :if={!@any_sites?} class="mt-12 rounded-lg border border-dashed border-zinc-300 p-10 text-center">
      <p class="text-sm text-zinc-600">No sites yet.</p>
      <p class="mt-1 text-xs text-zinc-500">Create the first site to start assigning employees.</p>
    </div>

    <.modal :if={@live_action in [:new, :edit]} id="site-modal" show on_cancel={JS.patch(~p"/sites")}>
      <.header>
        {@page_title}
        <:subtitle>Sites group attendance and payroll by project or location.</:subtitle>
      </.header>

      <.simple_form for={@form} id="site-form" phx-change="validate" phx-submit="save">
        <.input field={@form[:name]} label="Name" required />
        <.input field={@form[:location]} label="Location" placeholder="e.g. Westlands, Nairobi" />
        <.input field={@form[:active]} type="checkbox" label="Active" />
        <:actions>
          <.button phx-disable-with="Saving…">Save site</.button>
        </:actions>
      </.simple_form>
    </.modal>
    """
  end
end
