defmodule Casca.Repo.Migrations.AddRoleToUsers do
  use Ecto.Migration

  def change do
    alter table(:users) do
      add :role, :string, null: false, default: "site_manager"
    end

    create constraint(:users, :role_must_be_known,
             check: "role IN ('leadership', 'general_manager', 'site_manager', 'accounts')"
           )

    create index(:users, [:role])
  end
end
