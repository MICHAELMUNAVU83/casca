defmodule Casca.Sites do
  @moduledoc """
  The Sites context — work sites/projects employees are assigned to.
  """

  import Ecto.Query, warn: false
  alias Casca.Repo
  alias Casca.Sites.Site

  @doc """
  Returns sites in display order. Pass `active_only: true` to hide
  deactivated sites (the default lists everything for management screens).
  """
  def list_sites(opts \\ []) do
    query = from s in Site, order_by: [asc: s.name]

    query =
      if Keyword.get(opts, :active_only, false) do
        from s in query, where: s.active == true
      else
        query
      end

    Repo.all(query)
  end

  def get_site!(id), do: Repo.get!(Site, id)
  def get_site(id), do: Repo.get(Site, id)

  def create_site(attrs) do
    %Site{}
    |> Site.changeset(attrs)
    |> Repo.insert()
  end

  def update_site(%Site{} = site, attrs) do
    site
    |> Site.changeset(attrs)
    |> Repo.update()
  end

  def change_site(%Site{} = site, attrs \\ %{}) do
    Site.changeset(site, attrs)
  end

  @doc """
  Soft-delete: flips `active` to false rather than removing the row, so
  historical attendance/payroll records still resolve.
  """
  def deactivate_site(%Site{} = site), do: set_active(site, false)
  def reactivate_site(%Site{} = site), do: set_active(site, true)

  defp set_active(%Site{} = site, value) do
    site
    |> Site.changeset(%{active: value})
    |> Repo.update()
  end
end
