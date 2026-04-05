defmodule VibePhoenixWeb.Layouts do
  @moduledoc """
  This module holds layouts and related functionality
  used by your application.
  """
  use VibePhoenixWeb, :html

  alias VibePhoenix.Uploads
  alias VibePhoenixWeb.I18n

  # Embed all files in layouts/* within this module.
  # The default root.html.heex file contains the HTML
  # skeleton of your application, namely HTML headers
  # and other static content.
  embed_templates "layouts/*"

  @doc """
  Renders your app layout.

  This function is typically invoked from every template,
  and it often contains your application menu, sidebar,
  or similar.

  ## Examples

      <Layouts.app flash={@flash}>
        <h1>Content</h1>
      </Layouts.app>

  """
  attr :flash, :map, required: true, doc: "the map of flash messages"

  attr :current_scope, :map,
    default: nil,
    doc: "the current [scope](https://hexdocs.pm/phoenix/scopes.html)"

  attr :locale, :string, default: nil, doc: "the active locale"
  attr :current_user, :map, default: nil, doc: "the currently signed in user"

  slot :inner_block, required: true

  def app(assigns) do
    locale =
      assigns
      |> Map.get(:locale)
      |> I18n.normalize_locale()
      |> case do
        nil ->
          Gettext.get_locale(VibePhoenixWeb.Gettext)
          |> I18n.normalize_locale()
          |> Kernel.||(I18n.default_locale())

        normalized ->
          normalized
      end

    assigns =
      assigns
      |> assign(:locale, locale)
      |> assign(:header_avatar_url, user_avatar_url(assigns.current_user))

    ~H"""
    <header class="navbar px-4 sm:px-6 lg:px-8">
      <div class="flex-1">
        <a href="/" class="flex-1 flex w-fit items-center gap-2">
          <img src={~p"/images/logo.svg"} width="36" />
          <span class="text-sm font-semibold">VibePhoenix</span>
        </a>
      </div>
      <div class="flex-none">
        <ul class="flex flex-column px-1 space-x-4 items-center">
          <li :if={@current_user} class="hidden xl:block">
            <button
              type="button"
              data-copy-email
              data-copy-email-value={@current_user.email}
              data-copy-label={gettext("Copy email")}
              data-copied-label={gettext("Copied")}
              data-copy-toast={gettext("Copied to clipboard")}
              aria-label={gettext("Copy email")}
              title={gettext("Copy email")}
              class="group inline-flex max-w-[15rem] items-center gap-2 rounded-full border border-base-300 bg-base-100 px-3 py-1.5 text-xs text-base-content/80 transition hover:border-primary/50 hover:bg-primary/5"
            >
              <span data-copy-email-label class="truncate">{@current_user.email}</span>
              <span class="flex size-4 items-center justify-center text-base-content/60 transition group-hover:text-primary">
                <span data-copy-icon>
                  <.icon name="hero-clipboard-document" class="size-4" />
                </span>
                <span data-copied-icon class="hidden">
                  <.icon name="hero-check" class="size-4 text-success" />
                </span>
              </span>
            </button>
          </li>
          <li :if={@current_user}>
            <div class="dropdown dropdown-end">
              <button
                tabindex="0"
                type="button"
                class="btn btn-ghost btn-circle overflow-hidden"
                aria-label={gettext("Open user menu")}
              >
                <%= if @header_avatar_url do %>
                  <img
                    src={@header_avatar_url}
                    alt={gettext("Current avatar")}
                    class="h-9 w-9 rounded-full object-cover"
                  />
                <% else %>
                  <.icon name="hero-user-circle" class="size-7" />
                <% end %>
              </button>
              <ul
                tabindex="0"
                class="menu dropdown-content z-30 mt-3 w-48 rounded-box border border-base-300 bg-base-100 p-2 shadow-lg"
              >
                <li>
                  <.link href={~p"/profile"}>{gettext("Profile")}</.link>
                </li>
                <li>
                  <.link id="user-logout-link" href={~p"/users/log_out"} method="delete">
                    {gettext("Log out")}
                  </.link>
                </li>
              </ul>
            </div>
          </li>
          <li :if={!@current_user}>
            <.link href={~p"/users/register"} class="btn btn-ghost">{gettext("Register")}</.link>
          </li>
          <li :if={!@current_user}>
            <.link href={~p"/users/log_in"} class="btn btn-ghost">{gettext("Log in")}</.link>
          </li>
          <li>
            <.theme_toggle />
          </li>
          <li>
            <.language_switcher locale={@locale} />
          </li>
        </ul>
      </div>
    </header>

    <main class="px-4 py-8 sm:px-6 lg:px-8">
      <div :if={@current_user} class="mx-auto grid max-w-7xl gap-6 lg:grid-cols-[16rem_minmax(0,1fr)]">
        <aside class="rounded-box border border-base-300 bg-base-100 p-3 h-fit lg:sticky lg:top-6">
          <p class="mb-2 px-2 text-xs uppercase tracking-wide text-base-content/60">
            {gettext("Navigation")}
          </p>
          <nav class="menu w-full">
            <li>
              <.link href={~p"/feed"}><.icon name="hero-newspaper" /> {gettext("Feed")}</.link>
            </li>
            <li>
              <.link href={~p"/posts/new"}>
                <.icon name="hero-plus-circle" /> {gettext("Create Post")}
              </.link>
            </li>
            <li>
              <.link href={~p"/profile"}><.icon name="hero-user" /> {gettext("Profile")}</.link>
            </li>
          </nav>
        </aside>

        <section class="space-y-4">
          {render_slot(@inner_block)}
        </section>
      </div>

      <div :if={!@current_user} class="mx-auto max-w-2xl space-y-4">
        {render_slot(@inner_block)}
      </div>
    </main>

    <.flash_group flash={@flash} />
    """
  end

  @doc """
  Shows the flash group with standard titles and content.

  ## Examples

      <.flash_group flash={@flash} />
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} aria-live="polite">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />

      <.flash
        id="client-error"
        kind={:error}
        title={gettext("We can't find the internet")}
        phx-disconnected={show(".phx-client-error #client-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title={gettext("Something went wrong!")}
        phx-disconnected={show(".phx-server-error #server-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end

  @doc """
  Provides dark vs light theme toggle based on themes defined in app.css.

  See <head> in root.html.heex which applies the theme before page load.
  """
  def theme_toggle(assigns) do
    ~H"""
    <div class="card relative flex flex-row items-center border-2 border-base-300 bg-base-300 rounded-full">
      <div class="absolute w-1/3 h-full rounded-full border-1 border-base-200 bg-base-100 brightness-200 left-0 [[data-theme=light]_&]:left-1/3 [[data-theme=dark]_&]:left-2/3 transition-[left]" />

      <button
        class="flex p-2 cursor-pointer w-1/3"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="system"
      >
        <.icon name="hero-computer-desktop-micro" class="size-4 opacity-75 hover:opacity-100" />
      </button>

      <button
        class="flex p-2 cursor-pointer w-1/3"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="light"
      >
        <.icon name="hero-sun-micro" class="size-4 opacity-75 hover:opacity-100" />
      </button>

      <button
        class="flex p-2 cursor-pointer w-1/3"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="dark"
      >
        <.icon name="hero-moon-micro" class="size-4 opacity-75 hover:opacity-100" />
      </button>
    </div>
    """
  end

  attr :locale, :string, required: true

  def language_switcher(assigns) do
    ~H"""
    <div class="inline-flex items-center gap-1 rounded-full border border-base-300 bg-base-100 p-1 shadow-sm">
      <span class="sr-only">{gettext("Language")}</span>

      <.link
        href={~p"/locale/en"}
        aria-current={if(@locale == "en", do: "page", else: nil)}
        class={language_button_classes(@locale == "en")}
      >
        <.icon :if={@locale == "en"} name="hero-check" class="size-3.5" />
        {I18n.locale_label("en")}
      </.link>

      <.link
        href={~p"/locale/pl"}
        aria-current={if(@locale == "pl", do: "page", else: nil)}
        class={language_button_classes(@locale == "pl")}
      >
        <.icon :if={@locale == "pl"} name="hero-check" class="size-3.5" />
        {I18n.locale_label("pl")}
      </.link>
    </div>
    """
  end

  defp language_button_classes(true) do
    "inline-flex items-center gap-1 rounded-full px-3 py-1 text-xs font-semibold bg-primary text-primary-content ring-1 ring-primary/70 shadow-sm transition"
  end

  defp language_button_classes(false) do
    "inline-flex items-center gap-1 rounded-full px-3 py-1 text-xs font-semibold text-base-content/80 hover:bg-base-200 hover:text-base-content transition"
  end

  defp user_avatar_url(user), do: Uploads.user_avatar_url(user)
end
