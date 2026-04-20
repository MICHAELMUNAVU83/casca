defmodule Casca.Employees do
  @moduledoc """
  The Employees context — construction workers on the books.

  Employees are soft-deactivated rather than deleted so historical attendance
  and payroll rows keep resolving. Lists are always ordered by name for
  predictable UI output.
  """

  import Ecto.Query, warn: false
  alias Casca.Repo
  alias Casca.Employees.Employee

  @default_page_size 25

  @doc """
  Lists employees with optional filters.

  ## Options

    * `:search` — substring match (case-insensitive) against name, phone, id_number
    * `:classification_id` — filter by classification
    * `:site_id` — filter by site
    * `:active` — `:active` | `:inactive` | `:all` (default `:all`)
    * `:page` — 1-based page number (default 1)
    * `:page_size` — rows per page (default #{@default_page_size})

  Returns a map with `:entries`, `:page`, `:page_size`, `:total_count`,
  `:total_pages`.
  """
  def list_employees(opts \\ []) do
    page = max(Keyword.get(opts, :page, 1), 1)
    page_size = Keyword.get(opts, :page_size, @default_page_size)

    query = from e in Employee, preload: [:classification, :site]

    query =
      query
      |> apply_search(Keyword.get(opts, :search))
      |> apply_classification(Keyword.get(opts, :classification_id))
      |> apply_site(Keyword.get(opts, :site_id))
      |> apply_active(Keyword.get(opts, :active, :all))

    total_count = Repo.aggregate(query, :count, :id)
    total_pages = max(div(total_count + page_size - 1, page_size), 1)

    entries =
      query
      |> order_by([e], asc: e.name)
      |> limit(^page_size)
      |> offset(^((page - 1) * page_size))
      |> Repo.all()

    %{
      entries: entries,
      page: page,
      page_size: page_size,
      total_count: total_count,
      total_pages: total_pages
    }
  end

  defp apply_search(query, search) when is_binary(search) and byte_size(search) > 0 do
    pattern = "%" <> String.downcase(String.trim(search)) <> "%"

    from e in query,
      where:
        fragment("lower(?)", e.name) |> like(^pattern) or
          fragment("lower(coalesce(?, ''))", e.phone) |> like(^pattern) or
          fragment("lower(coalesce(?, ''))", e.id_number) |> like(^pattern)
  end

  defp apply_search(query, _), do: query

  defp apply_classification(query, nil), do: query
  defp apply_classification(query, ""), do: query

  defp apply_classification(query, id) do
    from e in query, where: e.classification_id == ^to_integer(id)
  end

  defp apply_site(query, nil), do: query
  defp apply_site(query, ""), do: query

  defp apply_site(query, id) do
    from e in query, where: e.site_id == ^to_integer(id)
  end

  defp apply_active(query, :active), do: from(e in query, where: e.active == true)
  defp apply_active(query, :inactive), do: from(e in query, where: e.active == false)
  defp apply_active(query, _), do: query

  defp to_integer(value) when is_integer(value), do: value
  defp to_integer(value) when is_binary(value), do: String.to_integer(value)

  def get_employee!(id) do
    Employee
    |> Repo.get!(id)
    |> Repo.preload([:classification, :site])
  end

  def get_employee(id) do
    case Repo.get(Employee, id) do
      nil -> nil
      employee -> Repo.preload(employee, [:classification, :site])
    end
  end

  def create_employee(attrs) do
    %Employee{}
    |> Employee.changeset(attrs)
    |> Repo.insert()
    |> preload_on_success()
  end

  def update_employee(%Employee{} = employee, attrs) do
    employee
    |> Employee.changeset(attrs)
    |> Repo.update()
    |> preload_on_success()
  end

  @doc """
  Soft-delete: flips `active` to false. Historical records stay attached to
  the employee row.
  """
  def deactivate_employee(%Employee{} = employee), do: set_active(employee, false)
  def reactivate_employee(%Employee{} = employee), do: set_active(employee, true)

  defp set_active(%Employee{} = employee, value) do
    employee
    |> Employee.changeset(%{active: value})
    |> Repo.update()
    |> preload_on_success()
  end

  def change_employee(%Employee{} = employee, attrs \\ %{}) do
    Employee.changeset(employee, attrs)
  end

  defp preload_on_success({:ok, employee}),
    do: {:ok, Repo.preload(employee, [:classification, :site])}

  defp preload_on_success(other), do: other
end
