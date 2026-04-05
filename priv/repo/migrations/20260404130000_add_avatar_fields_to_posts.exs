defmodule VibePhoenix.Repo.Migrations.AddAvatarFieldsToPosts do
  use Ecto.Migration

  def change do
    alter table(:posts) do
      add :avatar_key, :string
      add :avatar_content_type, :string
      add :avatar_original_name, :string
    end
  end
end
