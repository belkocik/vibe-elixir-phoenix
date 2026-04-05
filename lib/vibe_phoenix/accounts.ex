defmodule VibePhoenix.Accounts do
  @moduledoc """
  The Accounts context.
  """

  import Ecto.Query, warn: false

  alias VibePhoenix.Accounts.JWT
  alias VibePhoenix.Accounts.UserFollow
  alias VibePhoenix.Accounts.User
  alias VibePhoenix.Repo
  alias VibePhoenix.Uploads

  @timezones [
    "Etc/UTC",
    "Europe/Warsaw",
    "Europe/London",
    "America/New_York",
    "America/Chicago",
    "America/Los_Angeles",
    "Asia/Tokyo"
  ]

  def supported_timezones, do: @timezones

  def get_user(id) when is_integer(id), do: Repo.get(User, id)
  def get_user!(id) when is_integer(id), do: Repo.get!(User, id)
  def get_user_by_email(email) when is_binary(email), do: Repo.get_by(User, email: email)

  def register_user(attrs) when is_map(attrs) do
    %User{}
    |> User.registration_changeset(attrs)
    |> Repo.insert()
  end

  def change_user_registration(%User{} = user, attrs \\ %{}) do
    User.registration_changeset(user, attrs)
  end

  def change_user_profile(%User{} = user, attrs \\ %{}) do
    User.profile_changeset(user, attrs)
  end

  def update_user_profile(%User{} = user, attrs) when is_map(attrs) do
    user
    |> User.profile_changeset(attrs)
    |> Repo.update()
  end

  def update_user_avatar(%User{} = user, attrs) when is_map(attrs) do
    result =
      user
      |> User.avatar_changeset(attrs)
      |> Repo.update()

    cleanup_replaced_user_avatar(user, result)
    result
  end

  def authenticate_user(email, password) when is_binary(email) and is_binary(password) do
    user = get_user_by_email(email)

    if User.valid_password?(user, password) do
      {:ok, user}
    else
      {:error, :invalid_credentials}
    end
  end

  def generate_user_jwt(%User{id: id}), do: JWT.generate(id)
  def verify_user_jwt(token), do: JWT.verify(token)
  def jwt_max_age, do: JWT.max_age()

  def user_avatar_url(user, opts \\ []), do: Uploads.user_avatar_url(user, opts)

  def follow_user(%User{id: follower_id}, %User{id: followed_id})
      when follower_id == followed_id do
    {:error, :cannot_follow_self}
  end

  def follow_user(%User{id: follower_id}, %User{id: followed_id}) do
    %UserFollow{}
    |> UserFollow.changeset(%{follower_id: follower_id, followed_id: followed_id})
    |> Repo.insert(
      on_conflict: :nothing,
      conflict_target: [:follower_id, :followed_id]
    )
  end

  def unfollow_user(%User{id: follower_id}, %User{id: followed_id}) do
    from(uf in UserFollow,
      where: uf.follower_id == ^follower_id and uf.followed_id == ^followed_id
    )
    |> Repo.delete_all()

    :ok
  end

  def following_ids(%User{id: user_id}) do
    from(uf in UserFollow,
      where: uf.follower_id == ^user_id,
      select: uf.followed_id
    )
    |> Repo.all()
  end

  def member_since_local(%User{id: id}, locale \\ "en") do
    timestamp_format = timestamp_format(locale)

    from(u in User,
      where: u.id == ^id,
      select:
        fragment(
          "to_char(timezone(?, (? AT TIME ZONE 'UTC')), ?)",
          u.timezone,
          u.inserted_at,
          ^timestamp_format
        )
    )
    |> Repo.one()
  end

  defp cleanup_replaced_user_avatar(%User{} = old_user, {:ok, %User{} = new_user}) do
    if old_user.avatar_key != new_user.avatar_key do
      Uploads.delete_local_user_avatar(old_user)
    end
  end

  defp cleanup_replaced_user_avatar(_old_user, _result), do: :ok

  defp timestamp_format("pl"), do: "DD.MM.YYYY HH24:MI"
  defp timestamp_format(_locale), do: "YYYY-MM-DD HH24:MI"
end
