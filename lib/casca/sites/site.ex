defmodule Casca.Sites.Site do
  use Ecto.Schema
  import Ecto.Changeset

  schema "sites" do
    field :name, :string
    field :location, :string
    field :active, :boolean, default: true

    timestamps(type: :utc_datetime)
  end

  def changeset(site, attrs) do
    site
    |> cast(attrs, [:name, :location, :active])
    |> validate_required([:name])
    |> update_change(:name, &normalise_string/1)
    |> update_change(:location, &normalise_string/1)
    |> validate_length(:name, min: 2, max: 120)
    |> validate_length(:location, max: 160)
    |> unique_constraint(:name, name: :sites_name_unique_index, message: "is already taken")
  end

  defp normalise_string(nil), do: nil
  defp normalise_string(value) when is_binary(value), do: String.trim(value)
end
