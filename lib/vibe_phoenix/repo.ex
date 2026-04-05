defmodule VibePhoenix.Repo do
  use Ecto.Repo,
    otp_app: :vibe_phoenix,
    adapter: Ecto.Adapters.Postgres
end
