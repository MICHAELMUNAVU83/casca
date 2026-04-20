defmodule Casca.Repo do
  use Ecto.Repo,
    otp_app: :casca,
    adapter: Ecto.Adapters.Postgres
end
