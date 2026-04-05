defmodule VibePhoenixWeb.PostLive.Index do
  use VibePhoenixWeb, :live_view

  alias VibePhoenix.Accounts
  alias VibePhoenix.Blog
  alias VibePhoenixWeb.I18n

  @default_locale I18n.default_locale()

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <.header>
        {gettext("Feed")}
        <:subtitle>{gettext("Discover posts from all users or only the ones you follow.")}</:subtitle>
        <:actions>
          <.button id="feed-create-post-button" variant="primary" navigate={new_post_path(@locale)}>
            <.icon name="hero-plus" /> {gettext("Create Post")}
          </.button>
        </:actions>
      </.header>

      <div class="mb-4 flex items-center gap-2" id="feed-filters">
        <.link
          patch={feed_path(@locale, :all)}
          class={[
            "rounded-full border px-3 py-1 text-sm font-semibold transition",
            @filter == :all && "border-primary bg-primary text-primary-content",
            @filter != :all && "border-base-300 bg-base-100 hover:border-primary/50"
          ]}
        >
          {gettext("All posts")}
        </.link>

        <.link
          patch={feed_path(@locale, :following)}
          class={[
            "rounded-full border px-3 py-1 text-sm font-semibold transition",
            @filter == :following && "border-primary bg-primary text-primary-content",
            @filter != :following && "border-base-300 bg-base-100 hover:border-primary/50"
          ]}
        >
          {gettext("Following")}
        </.link>
      </div>

      <div id="feed-posts" phx-update="stream" class="space-y-4">
        <div
          id="feed-empty-state"
          class="hidden only:block rounded-box border border-base-300 bg-base-100 p-6 text-sm text-base-content/70"
        >
          {gettext("No posts in this feed yet.")}
        </div>

        <article
          :for={{dom_id, post} <- @streams.posts}
          id={dom_id}
          class="rounded-box border border-base-300 bg-base-100 p-4"
        >
          <div class="mb-3 flex items-start justify-between gap-3">
            <div>
              <p class="text-xs uppercase tracking-wide text-base-content/60">{gettext("Author")}</p>
              <p class="font-semibold">{author_email(post)}</p>
            </div>

            <button
              :if={follow_button_visible?(@current_user, post.user)}
              type="button"
              phx-click={follow_event(@following_ids, post.user.id)}
              phx-value-author_id={post.user.id}
              class={[
                "rounded-full border px-3 py-1 text-xs font-semibold transition",
                following?(@following_ids, post.user.id) &&
                  "border-base-300 bg-base-200 hover:border-error/40 hover:bg-error/10",
                not following?(@following_ids, post.user.id) &&
                  "border-primary/40 bg-primary/10 hover:bg-primary/20"
              ]}
            >
              {follow_label(@following_ids, post.user.id)}
            </button>
          </div>

          <div class="min-w-0">
            <h3 class="text-lg font-semibold leading-tight">{post.title}</h3>
            <p class="mt-1 whitespace-pre-line text-sm text-base-content/80">{post.body}</p>
            <div class="mt-3 flex items-center justify-between gap-3">
              <p class="text-xs text-base-content/60">
                {post_timestamp(post, @current_user, @locale)}
              </p>
              <.link
                navigate={show_path(post, @locale)}
                class="text-sm font-semibold text-primary hover:underline"
              >
                {gettext("Open post")}
              </.link>
            </div>
          </div>
        </article>
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Blog.subscribe()

    {:ok,
     socket
     |> assign(:page_title, gettext("Feed"))
     |> assign(:filter, :all)
     |> assign(:following_ids, MapSet.new(Accounts.following_ids(socket.assigns.current_user)))
     |> stream(:posts, [])}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    filter = parse_filter(params["filter"])

    {:noreply,
     socket
     |> assign(:filter, filter)
     |> refresh_feed()}
  end

  @impl true
  def handle_event("follow-user", %{"author_id" => author_id}, socket) do
    with {parsed_author_id, ""} <- Integer.parse(author_id),
         %{} = author <- Accounts.get_user(parsed_author_id),
         {:ok, _relation} <- Accounts.follow_user(socket.assigns.current_user, author) do
      following_ids = MapSet.put(socket.assigns.following_ids, parsed_author_id)

      {:noreply,
       socket
       |> assign(:following_ids, following_ids)
       |> refresh_feed()}
    else
      _ -> {:noreply, socket}
    end
  end

  def handle_event("unfollow-user", %{"author_id" => author_id}, socket) do
    with {parsed_author_id, ""} <- Integer.parse(author_id),
         %{} = author <- Accounts.get_user(parsed_author_id),
         :ok <- Accounts.unfollow_user(socket.assigns.current_user, author) do
      following_ids = MapSet.delete(socket.assigns.following_ids, parsed_author_id)

      {:noreply,
       socket
       |> assign(:following_ids, following_ids)
       |> refresh_feed()}
    else
      _ -> {:noreply, socket}
    end
  end

  @impl true
  def handle_info({:post_created, _post}, socket) do
    {:noreply, refresh_feed(socket)}
  end

  def handle_info({:post_updated, _post}, socket) do
    {:noreply, refresh_feed(socket)}
  end

  def handle_info({:post_deleted, _post}, socket) do
    {:noreply, refresh_feed(socket)}
  end

  defp refresh_feed(socket) do
    posts =
      Blog.list_feed_posts(
        socket.assigns.current_user,
        socket.assigns.filter,
        socket.assigns.locale
      )

    stream(socket, :posts, posts, reset: true)
  end

  defp parse_filter("following"), do: :following
  defp parse_filter(_), do: :all

  defp follow_button_visible?(current_user, user) do
    is_map(current_user) and is_map(user) and current_user.id != user.id
  end

  defp follow_event(following_ids, author_id) do
    if following?(following_ids, author_id), do: "unfollow-user", else: "follow-user"
  end

  defp follow_label(following_ids, author_id) do
    if following?(following_ids, author_id), do: gettext("Unfollow"), else: gettext("Follow")
  end

  defp following?(following_ids, author_id), do: MapSet.member?(following_ids, author_id)

  defp author_email(%{user: %{email: email}}), do: email
  defp author_email(_post), do: gettext("Unknown")

  defp post_timestamp(%{inserted_at_local: local}, %{timezone: timezone}, _locale)
       when is_binary(local) and is_binary(timezone) do
    "#{local} #{timezone}"
  end

  defp post_timestamp(%{inserted_at_local: local}, _current_user, _locale) when is_binary(local),
    do: local

  defp post_timestamp(%{inserted_at: inserted_at}, _current_user, "pl"),
    do: Calendar.strftime(inserted_at, "%d.%m.%Y %H:%M UTC")

  defp post_timestamp(%{inserted_at: inserted_at}, _current_user, _locale),
    do: Calendar.strftime(inserted_at, "%Y-%m-%d %H:%M UTC")

  defp show_path(post, locale) when locale == @default_locale, do: ~p"/posts/#{post}"
  defp show_path(post, locale), do: ~p"/posts/#{post}?locale=#{locale}"

  defp feed_path(locale, :all) when locale == @default_locale, do: ~p"/feed"
  defp feed_path(locale, :all), do: ~p"/feed?locale=#{locale}"

  defp feed_path(locale, :following) when locale == @default_locale,
    do: ~p"/feed?filter=following"

  defp feed_path(locale, :following), do: ~p"/feed?filter=following&locale=#{locale}"

  defp new_post_path(locale) when locale == @default_locale, do: ~p"/posts/new"
  defp new_post_path(locale), do: ~p"/posts/new?locale=#{locale}"
end
