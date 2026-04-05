defmodule VibePhoenixWeb.Plugs.Locale do
  @moduledoc false

  import Plug.Conn

  alias VibePhoenixWeb.I18n

  def init(opts), do: opts

  def call(conn, opts) do
    from_session? = Keyword.get(opts, :from_session, true)

    param_locale = I18n.normalize_locale(conn.params["locale"])

    session_locale =
      if from_session? do
        conn
        |> get_session("locale")
        |> I18n.normalize_locale()
      end

    accept_language =
      conn
      |> get_req_header("accept-language")
      |> List.first()

    user_locale =
      conn.assigns
      |> Map.get(:current_user)
      |> case do
        %{preferred_locale: locale} -> I18n.normalize_locale(locale)
        _ -> nil
      end

    locale =
      I18n.resolve_locale(%{
        param_locale: param_locale,
        session_locale: session_locale,
        user_locale: user_locale,
        accept_language: accept_language
      })

    Gettext.put_locale(VibePhoenixWeb.Gettext, locale)

    conn
    |> maybe_persist_locale(from_session?, param_locale, locale)
    |> assign(:locale, locale)
  end

  defp maybe_persist_locale(conn, true, param_locale, locale) when is_binary(param_locale) do
    put_session(conn, "locale", locale)
  end

  defp maybe_persist_locale(conn, _from_session?, _param_locale, _locale), do: conn
end
