defmodule VibePhoenixWeb.LocaleController do
  use VibePhoenixWeb, :controller

  alias VibePhoenix.Accounts
  alias VibePhoenixWeb.I18n

  def update(conn, %{"locale" => locale} = params) do
    selected_locale = I18n.normalize_locale(locale) || I18n.default_locale()

    Gettext.put_locale(VibePhoenixWeb.Gettext, selected_locale)

    conn =
      case conn.assigns[:current_user] do
        %{timezone: timezone} = user ->
          case Accounts.update_user_profile(user, %{
                 "preferred_locale" => selected_locale,
                 "timezone" => timezone
               }) do
            {:ok, updated_user} -> assign(conn, :current_user, updated_user)
            {:error, _changeset} -> conn
          end

        _ ->
          conn
      end

    conn
    |> put_session("locale", selected_locale)
    |> redirect(to: return_path(params, conn))
  end

  defp return_path(params, conn) do
    params["return_to"]
    |> safe_path()
    |> case do
      nil ->
        conn
        |> get_req_header("referer")
        |> List.first()
        |> safe_path()

      path ->
        path
    end
    |> case do
      nil -> ~p"/"
      path -> path
    end
  end

  defp safe_path(nil), do: nil

  defp safe_path(path) when is_binary(path) do
    uri = URI.parse(path)

    cond do
      is_binary(uri.path) and String.starts_with?(uri.path, "/") ->
        query = if uri.query, do: "?#{uri.query}", else: ""
        uri.path <> query

      true ->
        nil
    end
  end
end
