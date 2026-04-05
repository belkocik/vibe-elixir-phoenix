defmodule VibePhoenix.Blog do
  @moduledoc """
  The Blog context.
  """

  import Ecto.Query, warn: false
  alias VibePhoenix.Accounts
  alias VibePhoenix.Accounts.User
  alias VibePhoenix.Repo

  alias VibePhoenix.Blog.Post

  @post_operation_event [:vibe_phoenix, :blog, :post, :operation]
  @post_list_event [:vibe_phoenix, :blog, :post, :list]
  @posts_topic "posts"

  @doc """
  Returns the list of posts.

  ## Examples

      iex> list_posts()
      [%Post{}, ...]

  """
  def list_posts do
    posts = Repo.all(from p in Post, order_by: [desc: p.inserted_at], preload: [:user])
    :telemetry.execute(@post_list_event, %{count: length(posts)}, %{})
    posts
  end

  def list_feed_posts(%User{} = user, filter \\ :all, locale \\ "en") do
    timezone = user.timezone || "Etc/UTC"
    timestamp_format = timestamp_format(locale)

    base_query =
      case filter do
        :following ->
          following_ids = Accounts.following_ids(user)

          from p in Post,
            where: p.user_id in ^following_ids,
            order_by: [desc: p.inserted_at]

        _ ->
          from p in Post,
            where: not is_nil(p.user_id),
            order_by: [desc: p.inserted_at]
      end

    query =
      base_query
      |> preload([_p], [:user])
      |> select_merge([p], %{
        inserted_at_local:
          fragment(
            "to_char(timezone(?, (? AT TIME ZONE 'UTC')), ?)",
            ^timezone,
            p.inserted_at,
            ^timestamp_format
          )
      })

    Repo.all(query)
  end

  @doc """
  Gets a single post.

  Raises `Ecto.NoResultsError` if the Post does not exist.

  ## Examples

      iex> get_post!(123)
      %Post{}

      iex> get_post!(456)
      ** (Ecto.NoResultsError)

  """
  def get_post!(id) do
    post =
      Post
      |> Repo.get!(id)
      |> Repo.preload(:user)

    emit_operation(:get, :ok)
    post
  rescue
    error ->
      emit_operation(:get, :error)
      reraise(error, __STACKTRACE__)
  end

  def get_post(id) do
    case Repo.get(Post, id) do
      nil -> nil
      post -> Repo.preload(post, :user)
    end
  end

  def create_post_for_user(%User{} = user, attrs) do
    result =
      %Post{user_id: user.id}
      |> Post.changeset(attrs)
      |> Repo.insert()

    emit_result(:create, result)
    broadcast_result(result, :post_created)
    result
  end

  @doc """
  Creates a post.

  ## Examples

      iex> create_post(%{field: value})
      {:ok, %Post{}}

      iex> create_post(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_post(attrs) do
    result =
      %Post{}
      |> Post.changeset(attrs)
      |> Repo.insert()

    emit_result(:create, result)
    broadcast_result(result, :post_created)
    result
  end

  @doc """
  Updates a post.

  ## Examples

      iex> update_post(post, %{field: new_value})
      {:ok, %Post{}}

      iex> update_post(post, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_post(%Post{} = post, attrs) do
    result =
      post
      |> Post.changeset(attrs)
      |> Repo.update()

    emit_result(:update, result)
    broadcast_result(result, :post_updated)
    result
  end

  @doc """
  Deletes a post.

  ## Examples

      iex> delete_post(post)
      {:ok, %Post{}}

      iex> delete_post(post)
      {:error, %Ecto.Changeset{}}

  """
  def delete_post(%Post{} = post) do
    result = Repo.delete(post)
    emit_result(:delete, result)
    broadcast_result(result, :post_deleted)
    result
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking post changes.

  ## Examples

      iex> change_post(post)
      %Ecto.Changeset{data: %Post{}}

  """
  def change_post(%Post{} = post, attrs \\ %{}) do
    Post.changeset(post, attrs)
  end

  def posts_count do
    Repo.aggregate(Post, :count, :id)
  end

  def subscribe do
    Phoenix.PubSub.subscribe(VibePhoenix.PubSub, @posts_topic)
  end

  def subscribe_post(post_id) do
    Phoenix.PubSub.subscribe(VibePhoenix.PubSub, post_topic(post_id))
  end

  defp emit_result(action, {:ok, _record}), do: emit_operation(action, :ok)
  defp emit_result(action, {:error, _changeset}), do: emit_operation(action, :error)

  defp broadcast_result({:ok, post}, event) do
    Phoenix.PubSub.broadcast(VibePhoenix.PubSub, @posts_topic, {event, post})
    Phoenix.PubSub.broadcast(VibePhoenix.PubSub, post_topic(post.id), {event, post})
  end

  defp broadcast_result({:error, _changeset}, _event), do: :ok

  defp post_topic(post_id), do: "posts:#{post_id}"

  defp emit_operation(action, status) do
    :telemetry.execute(@post_operation_event, %{count: 1}, %{action: action, status: status})
  end

  defp timestamp_format("pl"), do: "DD.MM.YYYY HH24:MI"
  defp timestamp_format(_locale), do: "YYYY-MM-DD HH24:MI"
end
