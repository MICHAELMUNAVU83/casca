defmodule Casca.Classifications do
  @moduledoc """
  The Classifications context — employee trades/roles, each with a daily
  rate that drives payroll for daily-paid employees.
  """

  import Ecto.Query, warn: false
  alias Casca.Repo
  alias Casca.Classifications.Classification

  def list_classifications do
    Repo.all(from c in Classification, order_by: [asc: c.name])
  end

  def get_classification!(id), do: Repo.get!(Classification, id)
  def get_classification(id), do: Repo.get(Classification, id)

  def create_classification(attrs) do
    %Classification{}
    |> Classification.changeset(attrs)
    |> Repo.insert()
  end

  def update_classification(%Classification{} = classification, attrs) do
    classification
    |> Classification.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Updates only the daily rate. Used by the inline editor on the list view —
  keeps the name/uniqueness validation out of the path.
  """
  def update_daily_rate(%Classification{} = classification, attrs) do
    classification
    |> Classification.rate_changeset(attrs)
    |> Repo.update()
  end

  def change_classification(%Classification{} = classification, attrs \\ %{}) do
    Classification.changeset(classification, attrs)
  end

  def change_daily_rate(%Classification{} = classification, attrs \\ %{}) do
    Classification.rate_changeset(classification, attrs)
  end
end
