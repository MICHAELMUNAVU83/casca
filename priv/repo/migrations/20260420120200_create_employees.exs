defmodule Casca.Repo.Migrations.CreateEmployees do
  use Ecto.Migration

  def change do
    create table(:employees) do
      add :name, :string, null: false
      add :phone, :string
      add :id_number, :string
      add :employment_type, :string, null: false, default: "daily"
      add :active, :boolean, null: false, default: true

      add :classification_id,
          references(:classifications, on_delete: :restrict),
          null: false

      add :site_id, references(:sites, on_delete: :restrict), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:employees, [:classification_id])
    create index(:employees, [:site_id])
    create index(:employees, [:active])

    create unique_index(:employees, [:id_number],
             where: "id_number IS NOT NULL",
             name: :employees_id_number_unique_index
           )

    create constraint(:employees, :employment_type_valid,
             check: "employment_type IN ('daily', 'contract')"
           )
  end
end
