defmodule VibePhoenix.Accounts.UserFollow do
  use Ecto.Schema
  import Ecto.Changeset

  alias VibePhoenix.Accounts.User

  schema "user_follows" do
    belongs_to :follower, User
    belongs_to :followed, User

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(user_follow, attrs) do
    user_follow
    |> cast(attrs, [:follower_id, :followed_id])
    |> validate_required([:follower_id, :followed_id])
    |> validate_number(:follower_id, greater_than: 0)
    |> validate_number(:followed_id, greater_than: 0)
    |> unique_constraint([:follower_id, :followed_id])
  end
end
