defmodule VibePhoenix.Uploads do
  @moduledoc false

  alias VibePhoenix.Accounts.User
  alias VibePhoenixWeb.Endpoint

  @user_avatar_salt "user-avatar"
  @default_link_ttl 600
  @max_token_age 86_400
  @max_avatar_size 5_000_000
  @allowed_avatar_content_types MapSet.new(["image/jpeg", "image/png", "image/webp", "image/gif"])

  def persist_user_avatar_upload(%Plug.Upload{
        path: temporary_path,
        content_type: content_type,
        filename: filename
      }) do
    with :ok <- validate_avatar_content_type(content_type),
         :ok <- validate_upload_size(temporary_path) do
      File.mkdir_p!(user_avatar_dir())

      extension = extension_from_content_type(content_type)
      key = "#{Ecto.UUID.generate()}#{extension}"
      destination = Path.join(user_avatar_dir(), key)

      case File.cp(temporary_path, destination) do
        :ok ->
          {:ok,
           %{
             "avatar_key" => key,
             "avatar_content_type" => content_type,
             "avatar_original_name" => filename
           }}

        {:error, _reason} ->
          {:error, :upload_failed}
      end
    end
  end

  def persist_user_avatar_upload(_), do: {:error, :upload_failed}

  def user_avatar_url(user, opts \\ [])

  def user_avatar_url(%User{id: id, avatar_key: key}, opts) when is_binary(key) do
    ttl = Keyword.get(opts, :ttl, @default_link_ttl)
    expires_at = System.system_time(:second) + ttl

    token =
      Phoenix.Token.sign(
        Endpoint,
        @user_avatar_salt,
        %{"user_id" => id, "avatar_key" => key, "expires_at" => expires_at}
      )

    "/uploads/users/#{id}/avatar?token=#{URI.encode_www_form(token)}"
  end

  def user_avatar_url(_user, _opts), do: nil

  def verify_user_avatar_token(%User{id: id, avatar_key: avatar_key}, token) do
    with {:ok, payload} <-
           Phoenix.Token.verify(Endpoint, @user_avatar_salt, token, max_age: @max_token_age),
         true <- payload["user_id"] == id,
         true <- payload["avatar_key"] == avatar_key,
         true <- payload["expires_at"] >= System.system_time(:second) do
      :ok
    else
      _ -> :error
    end
  end

  def user_avatar_path(%User{avatar_key: key}) when is_binary(key) do
    Path.join(user_avatar_dir(), key)
  end

  def delete_local_user_avatar(%User{avatar_key: key}) when is_binary(key) do
    path = Path.join(user_avatar_dir(), key)

    case File.rm(path) do
      :ok -> :ok
      {:error, :enoent} -> :ok
      {:error, _reason} -> :ok
    end
  end

  def delete_local_user_avatar(_user), do: :ok

  def delete_local_user_avatar_by_key(key) when is_binary(key) do
    path = Path.join(user_avatar_dir(), key)

    case File.rm(path) do
      :ok -> :ok
      {:error, :enoent} -> :ok
      {:error, _reason} -> :ok
    end
  end

  defp user_avatar_dir do
    Application.app_dir(:vibe_phoenix, "priv/uploads/users")
  end

  defp validate_avatar_content_type(content_type) when is_binary(content_type) do
    if MapSet.member?(@allowed_avatar_content_types, content_type) do
      :ok
    else
      {:error, :invalid_type}
    end
  end

  defp validate_avatar_content_type(_), do: {:error, :invalid_type}

  defp validate_upload_size(path) when is_binary(path) do
    case File.stat(path) do
      {:ok, %{size: size}} when size <= @max_avatar_size -> :ok
      {:ok, _} -> {:error, :too_large}
      {:error, _reason} -> {:error, :upload_failed}
    end
  end

  defp extension_from_content_type("image/jpeg"), do: ".jpg"
  defp extension_from_content_type("image/png"), do: ".png"
  defp extension_from_content_type("image/webp"), do: ".webp"
  defp extension_from_content_type("image/gif"), do: ".gif"
  defp extension_from_content_type(_), do: ".bin"
end
