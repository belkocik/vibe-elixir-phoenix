defmodule VibePhoenix.Repo.Migrations.AddUserIdToPostsAndCreateUserFollows do
  use Ecto.Migration

  def change do
    alter table(:posts) do
      add :user_id, references(:users, on_delete: :delete_all)
    end

    create index(:posts, [:user_id])

    create table(:user_follows) do
      add :follower_id, references(:users, on_delete: :delete_all), null: false
      add :followed_id, references(:users, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:user_follows, [:follower_id])
    create index(:user_follows, [:followed_id])
    create unique_index(:user_follows, [:follower_id, :followed_id])
  end
end
