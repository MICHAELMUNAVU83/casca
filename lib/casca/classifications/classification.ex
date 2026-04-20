defmodule Casca.Classifications.Classification do
  use Ecto.Schema
  import Ecto.Changeset

  schema "classifications" do
    field :name, :string
    field :daily_rate, :decimal

    timestamps(type: :utc_datetime)
  end

  def changeset(classification, attrs) do
    classification
    |> cast(attrs, [:name, :daily_rate])
    |> validate_required([:name, :daily_rate])
    |> update_change(:name, &normalise_string/1)
    |> validate_length(:name, min: 2, max: 80)
    |> validate_number(:daily_rate, greater_than_or_equal_to: 0)
    |> unique_constraint(:name,
      name: :classifications_name_unique_index,
      message: "is already taken"
    )
  end

  @doc """
  Lighter-weight changeset used by the inline rate editor — only the rate is
  ever touched here, so we don't pull the name through validation.
  """
  def rate_changeset(classification, attrs) do
    classification
    |> cast(attrs, [:daily_rate])
    |> validate_required([:daily_rate])
    |> validate_number(:daily_rate, greater_than_or_equal_to: 0)
  end

  defp normalise_string(nil), do: nil
  defp normalise_string(value) when is_binary(value), do: String.trim(value)
end
