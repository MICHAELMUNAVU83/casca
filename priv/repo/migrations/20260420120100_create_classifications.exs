defmodule Casca.Repo.Migrations.CreateClassifications do
  use Ecto.Migration

  def change do
    create table(:classifications) do
      add :name, :string, null: false
      add :daily_rate, :decimal, precision: 12, scale: 2, null: false, default: 0

      timestamps(type: :utc_datetime)
    end

    create unique_index(:classifications, ["lower(name)"],
             name: :classifications_name_unique_index
           )

    create constraint(:classifications, :daily_rate_non_negative, check: "daily_rate >= 0")
  end
end
