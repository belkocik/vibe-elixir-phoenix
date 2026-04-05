defmodule VibePhoenixWeb.UserAuth do
  @moduledoc false

  use VibePhoenixWeb, :verified_routes
  use Gettext, backend: VibePhoenixWeb.Gettext

  import Phoenix.Controller
  import Plug.Conn

  alias VibePhoenix.Accounts

  @jwt_cookie "_vibe_phoenix_user_jwt"

  def log_in_user(conn, user) do
    token = Accounts.generate_user_jwt(user)

    conn
    |> renew_session()
    |> put_session(:user_id, user.id)
    |> put_session("locale", user.preferred_locale)
    |> put_resp_cookie(@jwt_cookie, token, jwt_cookie_options(conn))
  end

  def log_out_user(conn) do
    conn
    |> renew_session()
    |> delete_resp_cookie(@jwt_cookie, jwt_cookie_options(conn))
  end

  def fetch_current_user(conn, _opts) do
    conn = fetch_cookies(conn)

    {conn, user} =
      case fetch_user_from_session(conn) do
        {conn, nil} -> fetch_user_from_jwt_cookie(conn)
        {conn, user} -> {conn, user}
      end

    assign(conn, :current_user, user)
  end

  def require_authenticated_user(conn, _opts) do
    if conn.assigns[:current_user] do
      conn
    else
      conn
      |> put_flash(:error, gettext("You must log in to access this page."))
      |> redirect(to: ~p"/users/log_in")
      |> halt()
    end
  end

  def redirect_if_user_is_authenticated(conn, _opts) do
    if conn.assigns[:current_user] do
      conn
      |> redirect(to: ~p"/feed")
      |> halt()
    else
      conn
    end
  end

  defp fetch_user_from_session(conn) do
    user =
      conn
      |> get_session(:user_id)
      |> normalize_user_id()
      |> case do
        nil -> nil
        user_id -> Accounts.get_user(user_id)
      end

    {conn, user}
  end

  defp fetch_user_from_jwt_cookie(conn) do
    case conn.cookies[@jwt_cookie] do
      token when is_binary(token) ->
        with {:ok, user_id} <- Accounts.verify_user_jwt(token),
             %{} = user <- Accounts.get_user(user_id) do
          {put_session(conn, :user_id, user.id), user}
        else
          _ -> {conn, nil}
        end

      _ ->
        {conn, nil}
    end
  end

  defp renew_session(conn) do
    conn
    |> configure_session(renew: true)
    |> clear_session()
  end

  defp jwt_cookie_options(conn) do
    [
      max_age: Accounts.jwt_max_age(),
      same_site: "Lax",
      http_only: true,
      secure: secure_cookie?(conn)
    ]
  end

  defp secure_cookie?(conn) do
    Application.get_env(:vibe_phoenix, :secure_auth_cookies, false) || conn.scheme == :https
  end

  defp normalize_user_id(user_id) when is_integer(user_id), do: user_id

  defp normalize_user_id(user_id) when is_binary(user_id) do
    case Integer.parse(user_id) do
      {parsed_id, ""} -> parsed_id
      _ -> nil
    end
  end

  defp normalize_user_id(_), do: nil
end
