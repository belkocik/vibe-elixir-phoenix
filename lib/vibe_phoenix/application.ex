defmodule VibePhoenix.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      VibePhoenixWeb.Telemetry,
      VibePhoenix.Repo,
      {Ecto.Migrator,
       repos: Application.fetch_env!(:vibe_phoenix, :ecto_repos), skip: skip_migrations?()},
      {DNSCluster, query: Application.get_env(:vibe_phoenix, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: VibePhoenix.PubSub},
      # Start a worker by calling: VibePhoenix.Worker.start_link(arg)
      # {VibePhoenix.Worker, arg},
      # Start to serve requests, typically the last entry
      VibePhoenixWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: VibePhoenix.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    VibePhoenixWeb.Endpoint.config_change(changed, removed)
    :ok
  end

  defp skip_migrations?() do
    # By default, migrations are run when not in release mode
    System.get_env("RELEASE_NAME") == nil
  end
end
