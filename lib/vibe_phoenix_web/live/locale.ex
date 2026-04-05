defmodule VibePhoenixWeb.Live.Locale do
  @moduledoc false

  import Phoenix.Component

  alias VibePhoenixWeb.I18n

  def on_mount(:default, params, session, socket) do
    connect_locale =
      socket
      |> Phoenix.LiveView.get_connect_params()
      |> case do
        %{"locale" => locale} -> I18n.normalize_locale(locale)
        _ -> nil
      end

    user_locale =
      socket.assigns
      |> Map.get(:current_user)
      |> case do
        %{preferred_locale: locale} -> I18n.normalize_locale(locale)
        _ -> nil
      end

    locale =
      I18n.resolve_locale(%{
        param_locale: I18n.normalize_locale(params["locale"]),
        session_locale: I18n.normalize_locale(session["locale"]),
        user_locale: user_locale,
        connect_locale: connect_locale
      })

    Gettext.put_locale(VibePhoenixWeb.Gettext, locale)

    {:cont, assign(socket, :locale, locale)}
  end
end
