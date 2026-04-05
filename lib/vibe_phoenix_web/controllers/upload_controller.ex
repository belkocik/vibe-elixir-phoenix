defmodule VibePhoenixWeb.UploadController do
  use VibePhoenixWeb, :controller

  alias VibePhoenix.Accounts
  alias VibePhoenix.Uploads

  def user_avatar(conn, %{"id" => id, "token" => token}) do
    case parse_id(id) do
      {:ok, parsed_id} ->
        case Accounts.get_user(parsed_id) do
          nil ->
            send_resp(conn, 404, gettext("Not found"))

          user ->
            with :ok <- Uploads.verify_user_avatar_token(user, token),
                 path <- Uploads.user_avatar_path(user),
                 true <- File.exists?(path) do
              conn
              |> put_resp_content_type(user.avatar_content_type || MIME.from_path(path))
              |> put_resp_header("cache-control", "private, max-age=0, no-cache")
              |> send_file(200, path)
            else
              _ -> send_resp(conn, 404, gettext("Not found"))
            end
        end

      :error ->
        send_resp(conn, 404, gettext("Not found"))
    end
  end

  def user_avatar(conn, _params), do: send_resp(conn, 404, gettext("Not found"))

  defp parse_id(id) when is_binary(id) do
    case Integer.parse(id) do
      {parsed_id, ""} -> {:ok, parsed_id}
      _ -> :error
    end
  end

  defp parse_id(_), do: :error
end
