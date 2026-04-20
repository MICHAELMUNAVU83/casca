defmodule Casca.Employees.Employee do
  use Ecto.Schema
  import Ecto.Changeset

  alias Casca.Classifications.Classification
  alias Casca.Sites.Site

  @employment_types [:daily, :contract]

  schema "employees" do
    field :name, :string
    field :phone, :string
    field :id_number, :string
    field :employment_type, Ecto.Enum, values: @employment_types, default: :daily
    field :active, :boolean, default: true

    belongs_to :classification, Classification
    belongs_to :site, Site

    timestamps(type: :utc_datetime)
  end

  def employment_types, do: @employment_types

  def changeset(employee, attrs) do
    employee
    |> cast(attrs, [
      :name,
      :phone,
      :id_number,
      :employment_type,
      :active,
      :classification_id,
      :site_id
    ])
    |> validate_required([:name, :employment_type, :classification_id, :site_id])
    |> update_change(:name, &normalise_string/1)
    |> update_change(:phone, &normalise_string/1)
    |> update_change(:id_number, &normalise_string/1)
    |> validate_length(:name, min: 2, max: 120)
    |> validate_length(:phone, max: 32)
    |> validate_length(:id_number, max: 32)
    |> validate_inclusion(:employment_type, @employment_types)
    |> assoc_constraint(:classification)
    |> assoc_constraint(:site)
    |> unique_constraint(:id_number, name: :employees_id_number_unique_index)
  end

  defp normalise_string(nil), do: nil

  defp normalise_string(value) when is_binary(value) do
    case String.trim(value) do
      "" -> nil
      trimmed -> trimmed
    end
  end
end
