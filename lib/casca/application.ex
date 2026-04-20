defmodule Casca.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      CascaWeb.Telemetry,
      Casca.Repo,
      {DNSCluster, query: Application.get_env(:casca, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Casca.PubSub},
      # Start the Finch HTTP client for sending emails
      {Finch, name: Casca.Finch},
      # Start a worker by calling: Casca.Worker.start_link(arg)
      # {Casca.Worker, arg},
      # Start to serve requests, typically the last entry
      CascaWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Casca.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    CascaWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
