defmodule VibePhoenixWeb.PostLive.Form do
  use VibePhoenixWeb, :live_view

  alias VibePhoenix.Blog
  alias VibePhoenix.Blog.Post
  alias VibePhoenixWeb.I18n

  @default_locale I18n.default_locale()

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <.header>
        {@page_title}
        <:subtitle>{gettext("Use this form to manage post records in your database.")}</:subtitle>
      </.header>

      <.form for={@form} id="post-form" phx-change="validate" phx-submit="save" novalidate>
        <.input field={@form[:title]} type="text" label={gettext("Title")} />
        <.input field={@form[:body]} type="textarea" label={gettext("Body")} />

        <footer>
          <.button phx-disable-with={gettext("Saving...")} variant="primary">
            {gettext("Save Post")}
          </.button>
          <.button
            :if={@live_action == :edit && can_edit?(@current_user, @post)}
            id="edit-delete-post-button"
            type="button"
            class="btn btn-error btn-soft"
            phx-click="open_delete_modal"
          >
            {gettext("Delete post")}
          </.button>
          <.button navigate={return_path(@return_to, @post, @locale)}>{gettext("Cancel")}</.button>
        </footer>
      </.form>

      <div :if={@delete_modal_open} id="edit-delete-post-modal" class="modal modal-open">
        <div class="modal-box">
          <h3 class="text-lg font-semibold">{gettext("Are you sure?")}</h3>
          <div class="modal-action">
            <button
              id="edit-cancel-delete-post-button"
              type="button"
              class="btn"
              phx-click="close_delete_modal"
            >
              {gettext("Cancel")}
            </button>
            <button
              id="edit-confirm-delete-post-button"
              type="button"
              class="btn btn-error"
              phx-click="delete"
            >
              {gettext("Delete post")}
            </button>
          </div>
        </div>
        <button
          id="edit-delete-post-modal-backdrop"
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
  def mount(params, _session, socket) do
    {:ok,
     socket
     |> assign(:return_to, return_to(params["return_to"]))
     |> assign(:delete_modal_open, false)
     |> apply_action(socket.assigns.live_action, params)}
  end

  defp return_to("show"), do: "show"
  defp return_to(_), do: "index"

  defp apply_action(socket, :edit, %{"id" => id}) do
    post = Blog.get_post!(id)
    if connected?(socket), do: Blog.subscribe_post(post.id)

    if can_edit?(socket.assigns.current_user, post) do
      socket
      |> assign(:page_title, gettext("Edit Post"))
      |> assign(:post, post)
      |> assign(:form, to_form(Blog.change_post(post)))
    else
      socket
      |> put_flash(:error, gettext("You can edit only your own posts"))
      |> push_navigate(to: feed_path(socket.assigns.locale))
    end
  end

  defp apply_action(socket, :new, _params) do
    post = %Post{}

    socket
    |> assign(:page_title, gettext("New Post"))
    |> assign(:post, post)
    |> assign(:form, to_form(Blog.change_post(post)))
  end

  @impl true
  def handle_event("validate", %{"post" => post_params}, socket) do
    changeset = Blog.change_post(socket.assigns.post, post_params)
    {:noreply, assign(socket, form: to_form(changeset, action: :validate))}
  end

  def handle_event("save", %{"post" => post_params}, socket) do
    save_post(socket, socket.assigns.live_action, post_params)
  end

  def handle_event("open_delete_modal", _params, socket) do
    if socket.assigns.live_action == :edit and
         can_edit?(socket.assigns.current_user, socket.assigns.post) do
      {:noreply, assign(socket, :delete_modal_open, true)}
    else
      {:noreply, put_flash(socket, :error, gettext("You can delete only your own posts"))}
    end
  end

  def handle_event("close_delete_modal", _params, socket) do
    {:noreply, assign(socket, :delete_modal_open, false)}
  end

  def handle_event("delete", _params, socket) do
    if socket.assigns.live_action == :edit and
         can_edit?(socket.assigns.current_user, socket.assigns.post) do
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

  @impl true
  def handle_info({:post_updated, post}, socket) do
    if socket.assigns.live_action == :edit and socket.assigns.post.id == post.id do
      changeset = socket.assigns.form.source

      socket =
        if changeset.changes == %{} do
          socket
          |> assign(:post, post)
          |> assign(:form, to_form(Blog.change_post(post)))
          |> put_flash(:info, gettext("Post was updated in another tab"))
        else
          socket
          |> assign(:post, post)
          |> put_flash(
            :info,
            gettext("Post changed in another tab. Review your changes before saving.")
          )
        end

      {:noreply, socket}
    else
      {:noreply, socket}
    end
  end

  def handle_info({:post_deleted, _post}, socket) do
    {:noreply,
     socket
     |> put_flash(:error, gettext("Post was deleted in another tab"))
     |> push_navigate(to: feed_path(socket.assigns.locale))}
  end

  defp save_post(socket, :edit, post_params) do
    if can_edit?(socket.assigns.current_user, socket.assigns.post) do
      case Blog.update_post(socket.assigns.post, post_params) do
        {:ok, post} ->
          {:noreply,
           socket
           |> put_flash(:info, gettext("Post updated successfully"))
           |> push_navigate(
             to: return_path(socket.assigns.return_to, post, socket.assigns.locale)
           )}

        {:error, %Ecto.Changeset{} = changeset} ->
          {:noreply, assign(socket, form: to_form(changeset))}
      end
    else
      {:noreply,
       socket
       |> put_flash(:error, gettext("You can edit only your own posts"))
       |> push_navigate(to: feed_path(socket.assigns.locale))}
    end
  end

  defp save_post(socket, :new, post_params) do
    case socket.assigns.current_user do
      %{} = user ->
        case Blog.create_post_for_user(user, post_params) do
          {:ok, post} ->
            {:noreply,
             socket
             |> put_flash(:info, gettext("Post created successfully"))
             |> push_navigate(
               to: return_path(socket.assigns.return_to, post, socket.assigns.locale)
             )}

          {:error, %Ecto.Changeset{} = changeset} ->
            {:noreply, assign(socket, form: to_form(changeset))}
        end

      _ ->
        {:noreply, put_flash(socket, :error, gettext("You must log in to access this page."))}
    end
  end

  defp return_path("index", _post, locale), do: feed_path(locale)

  defp return_path("show", post, locale) when locale == @default_locale,
    do: ~p"/posts/#{post}"

  defp return_path("show", post, locale), do: ~p"/posts/#{post}?locale=#{locale}"

  defp feed_path(locale) when locale == @default_locale, do: ~p"/feed"
  defp feed_path(locale), do: ~p"/feed?locale=#{locale}"

  defp can_edit?(%{id: user_id}, %{user_id: post_user_id}), do: user_id == post_user_id
  defp can_edit?(_current_user, _post), do: false
end
