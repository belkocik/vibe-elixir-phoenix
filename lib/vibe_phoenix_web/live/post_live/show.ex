defmodule VibePhoenixWeb.PostLive.Show do
  use VibePhoenixWeb, :live_view

  alias VibePhoenix.Blog
  alias VibePhoenixWeb.I18n

  @default_locale I18n.default_locale()

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <.header>
        {gettext("Post")} {@post.id}
        <:subtitle>{gettext("This is a post record from your database.")}</:subtitle>
        <:actions>
          <.button navigate={feed_path(@locale)}>
            <.icon name="hero-arrow-left" />
          </.button>
          <.button
            :if={can_edit?(@current_user, @post)}
            id="show-delete-post-button"
            type="button"
            class="btn btn-error btn-soft"
            phx-click="open_delete_modal"
          >
            <.icon name="hero-trash" /> {gettext("Delete post")}
          </.button>
          <.button
            :if={can_edit?(@current_user, @post)}
            variant="primary"
            navigate={edit_path(@post, @locale)}
          >
            <.icon name="hero-pencil-square" /> {gettext("Edit post")}
          </.button>
        </:actions>
      </.header>

      <.list>
        <:item title={gettext("Title")}>{@post.title}</:item>
        <:item title={gettext("Body")}>{@post.body}</:item>
        <:item title={gettext("Author")}>{author_email(@post)}</:item>
      </.list>

      <div :if={@delete_modal_open} id="show-delete-post-modal" class="modal modal-open">
        <div class="modal-box">
          <h3 class="text-lg font-semibold">{gettext("Are you sure?")}</h3>
          <div class="modal-action">
            <button
              id="show-cancel-delete-post-button"
              type="button"
              class="btn"
              phx-click="close_delete_modal"
            >
              {gettext("Cancel")}
            </button>
            <button
              id="show-confirm-delete-post-button"
              type="button"
              class="btn btn-error"
              phx-click="delete"
            >
              {gettext("Delete post")}
            </button>
          </div>
        </div>
        <button
          id="show-delete-post-modal-backdrop"
          type="button"
          class="modal-backdrop"
          phx-click="close_delete_modal"
          aria-label={gettext("Cancel")}
        >
        </button>
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    if connected?(socket), do: Blog.subscribe_post(id)

    {:ok,
     socket
     |> assign(:page_title, gettext("Show Post"))
     |> assign(:delete_modal_open, false)
     |> assign(:post, Blog.get_post!(id))}
  end

  @impl true
  def handle_info({:post_updated, post}, socket) do
    {:noreply, assign(socket, :post, post)}
  end

  def handle_info({:post_deleted, _post}, socket) do
    {:noreply,
     socket
     |> put_flash(:info, gettext("Post was deleted"))
     |> push_navigate(to: feed_path(socket.assigns.locale))}
  end

  @impl true
  def handle_event("open_delete_modal", _params, socket) do
    if can_edit?(socket.assigns.current_user, socket.assigns.post) do
      {:noreply, assign(socket, :delete_modal_open, true)}
    else
      {:noreply, put_flash(socket, :error, gettext("You can delete only your own posts"))}
    end
  end

  def handle_event("close_delete_modal", _params, socket) do
    {:noreply, assign(socket, :delete_modal_open, false)}
  end

  def handle_event("delete", _params, socket) do
    if can_edit?(socket.assigns.current_user, socket.assigns.post) do
      case Blog.delete_post(socket.assigns.post) do
        {:ok, _deleted_post} ->
          {:noreply,
           socket
           |> put_flash(:info, gettext("Post deleted successfully"))
           |> push_navigate(to: feed_path(socket.assigns.locale))}

        {:error, _changeset} ->
          {:noreply, put_flash(socket, :error, gettext("Unable to delete post"))}
      end
    else
      {:noreply, put_flash(socket, :error, gettext("You can delete only your own posts"))}
    end
  end

  defp author_email(%{user: %{email: email}}), do: email
  defp author_email(_post), do: gettext("Unknown")

  defp can_edit?(%{id: user_id}, %{user_id: post_user_id}), do: user_id == post_user_id
  defp can_edit?(_current_user, _post), do: false

  defp feed_path(locale) when locale == @default_locale, do: ~p"/feed"
  defp feed_path(locale), do: ~p"/feed?locale=#{locale}"

  defp edit_path(post, locale) when locale == @default_locale,
    do: ~p"/posts/#{post}/edit?return_to=show"

  defp edit_path(post, locale), do: ~p"/posts/#{post}/edit?return_to=show&locale=#{locale}"
end
