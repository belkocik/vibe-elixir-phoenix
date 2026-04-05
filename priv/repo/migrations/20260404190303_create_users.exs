defmodule VibePhoenix.Repo.Migrations.CreateUsers do
  use Ecto.Migration

  def change do
    create table(:users) do
      add :email, :string, null: false
      add :hashed_password, :string, null: false
      add :preferred_locale, :string, null: false, default: "en"
      add :timezone, :string, null: false, default: "Etc/UTC"

      timestamps(type: :utc_datetime)
    end

    create unique_index(:users, [:email])
  end
end
