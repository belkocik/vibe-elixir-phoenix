defmodule VibePhoenix.Repo.Migrations.AddAvatarFieldsToUsers do
  use Ecto.Migration

  def change do
    alter table(:users) do
      add :avatar_key, :string
      add :avatar_content_type, :string
      add :avatar_original_name, :string
    end
  end
end
