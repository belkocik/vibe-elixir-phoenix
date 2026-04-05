defmodule VibePhoenix.Repo.Migrations.RemoveAvatarFieldsFromPosts do
  use Ecto.Migration

  def change do
    alter table(:posts) do
      remove :avatar_key, :string
      remove :avatar_content_type, :string
      remove :avatar_original_name, :string
    end
  end
end
