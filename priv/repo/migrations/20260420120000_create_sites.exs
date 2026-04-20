defmodule Casca.Repo.Migrations.CreateSites do
  use Ecto.Migration

  def change do
    create table(:sites) do
      add :name, :string, null: false
      add :location, :string
      add :active, :boolean, null: false, default: true

      timestamps(type: :utc_datetime)
    end

    create unique_index(:sites, ["lower(name)"], name: :sites_name_unique_index)
    create index(:sites, [:active])
  end
end
