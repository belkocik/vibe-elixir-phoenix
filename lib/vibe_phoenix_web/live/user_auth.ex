defmodule VibePhoenixWeb.Live.UserAuth do
  @moduledoc false

  use Gettext, backend: VibePhoenixWeb.Gettext
  use VibePhoenixWeb, :verified_routes

  import Phoenix.Component
  import Phoenix.LiveView

  alias VibePhoenix.Accounts

  def on_mount(:mount_current_user, _params, session, socket) do
    {:cont, assign(socket, :current_user, user_from_session(session))}
  end

  def on_mount(:ensure_authenticated, _params, session, socket) do
    if user = user_from_session(session) do
      {:cont, assign(socket, :current_user, user)}
    else
      {:halt,
       socket
       |> put_flash(:error, gettext("You must log in to access this page."))
       |> redirect(to: ~p"/users/log_in")}
    end
  end

  defp user_from_session(session) do
    session
    |> Map.get("user_id")
    |> normalize_user_id()
    |> case do
      nil -> nil
      user_id -> Accounts.get_user(user_id)
    end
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
