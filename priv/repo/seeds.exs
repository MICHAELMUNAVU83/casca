# Script for populating the database. Run with:
#
#     mix run priv/repo/seeds.exs
#
# Idempotent: re-running will not create duplicate users.

alias Casca.Accounts
alias Casca.Accounts.User
alias Casca.Classifications
alias Casca.Classifications.Classification
alias Casca.Repo

# Phoenix's generated registration_changeset enforces min password length of
# 12; seed passwords comply with that.
default_password = "CascaSeed2026!"

seed_users = [
  %{email: "leadership@casca.test", role: :leadership},
  %{email: "gm@casca.test", role: :general_manager},
  %{email: "site@casca.test", role: :site_manager},
  %{email: "accounts@casca.test", role: :accounts}
]

Enum.each(seed_users, fn %{email: email, role: role} ->
  case Accounts.get_user_by_email(email) do
    %User{} = existing ->
      if existing.role != role do
        {:ok, _} = Accounts.update_user_role(existing, role)
        IO.puts("Updated role for #{email} -> #{role}")
      else
        IO.puts("User already seeded: #{email} (#{role})")
      end

    nil ->
      {:ok, user} = Accounts.register_user(%{email: email, password: default_password})
      {:ok, user} = Accounts.update_user_role(user, role)
      IO.puts("Created #{user.email} as #{user.role}")
  end
end)

default_classifications = [
  # Leadership / supervisory
  %{name: "Foreman", daily_rate: Decimal.new("1500.00")},
  %{name: "Site Supervisor", daily_rate: Decimal.new("1800.00")},
  %{name: "Accounts", daily_rate: Decimal.new("1700.00")},
  # Trades
  %{name: "Welder", daily_rate: Decimal.new("1200.00")},
  %{name: "Mason", daily_rate: Decimal.new("1100.00")},
  %{name: "Steel Fixer", daily_rate: Decimal.new("1100.00")},
  %{name: "Electrician", daily_rate: Decimal.new("1300.00")},
  %{name: "Plumber", daily_rate: Decimal.new("1300.00")},
  %{name: "Carpenter", daily_rate: Decimal.new("1100.00")},
  # General labour
  %{name: "Casual (Mtu wa Mkono)", daily_rate: Decimal.new("700.00")}
]

Enum.each(default_classifications, fn %{name: name} = attrs ->
  case Repo.get_by(Classification, name: name) do
    %Classification{} ->
      IO.puts("Classification already seeded: #{name}")

    nil ->
      {:ok, _} = Classifications.create_classification(attrs)
      IO.puts("Created classification: #{name}")
  end
end)

IO.puts("""

Seed complete.

  Default password for all seeded users: #{default_password}

  leadership@casca.test   — Leadership (admin)
  gm@casca.test           — General Manager
  site@casca.test         — Site Manager
  accounts@casca.test     — Accounts

Default classifications seeded with placeholder daily rates — Leadership
should review them in the Classifications screen.
""")
