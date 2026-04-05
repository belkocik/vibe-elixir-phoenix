defmodule VibePhoenixWeb.UserProfileController do
  use VibePhoenixWeb, :controller

  import VibePhoenixWeb.UserAuth

  alias VibePhoenix.Accounts
  alias VibePhoenixWeb.I18n
  alias VibePhoenix.Uploads

  plug :require_authenticated_user

  def show(conn, _params) do
    user = conn.assigns.current_user

    render(
      conn,
      :show,
      profile_assigns(user, Accounts.change_user_profile(user), conn.assigns.locale)
    )
  end

  def update(conn, %{"user" => user_params}) do
    user = conn.assigns.current_user

    case Accounts.update_user_profile(user, user_params) do
      {:ok, updated_user} ->
        conn
        |> put_session("locale", updated_user.preferred_locale)
        |> put_flash(:info, gettext("Profile updated successfully"))
        |> redirect(to: ~p"/profile")

      {:error, changeset} ->
        render(conn, :show, profile_assigns(user, changeset, conn.assigns.locale))
    end
  end

  def upload_avatar(conn, params) do
    user = conn.assigns.current_user

    case extract_avatar_upload(params) do
      {:ok, avatar_upload} ->
        handle_avatar_upload(conn, user, avatar_upload)

      :error ->
        conn
        |> put_flash(:error, gettext("Upload failed"))
        |> redirect(to: ~p"/profile")
    end
  end

  def sync_timezone(conn, %{"timezone" => timezone}) do
    user = conn.assigns.current_user

    case Accounts.update_user_profile(user, %{
           "preferred_locale" => user.preferred_locale,
           "timezone" => timezone
         }) do
      {:ok, updated_user} ->
        conn
        |> assign(:current_user, updated_user)
        |> json(%{ok: true, timezone: updated_user.timezone})

      {:error, _changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{ok: false, error: gettext("Invalid timezone")})
    end
  end

  def sync_timezone(conn, _params) do
    conn
    |> put_status(:unprocessable_entity)
    |> json(%{ok: false, error: gettext("Invalid timezone")})
  end

  defp locale_options do
    Enum.map(I18n.supported_locales(), fn locale ->
      {I18n.locale_label(locale), locale}
    end)
  end

  defp profile_assigns(user, changeset, locale) do
    %{
      user: user,
      form: Phoenix.Component.to_form(changeset),
      avatar_form: Phoenix.Component.to_form(%{}, as: :user),
      locale_options: locale_options(),
      avatar_url: Accounts.user_avatar_url(user),
      member_since_local:
        Accounts.member_since_local(user, locale) || fallback_member_since(user, locale)
    }
  end

  defp fallback_member_since(user, "pl"),
    do: Calendar.strftime(user.inserted_at, "%d.%m.%Y %H:%M")

  defp fallback_member_since(user, _locale),
    do: Calendar.strftime(user.inserted_at, "%Y-%m-%d %H:%M")

  defp extract_avatar_upload(%{"user" => %{"avatar" => %Plug.Upload{} = upload}}),
    do: {:ok, upload}

  defp extract_avatar_upload(_params), do: :error

  defp handle_avatar_upload(conn, user, avatar_upload) do
    case Uploads.persist_user_avatar_upload(avatar_upload) do
      {:ok, avatar_attrs} ->
        case Accounts.update_user_avatar(user, avatar_attrs) do
          {:ok, _updated_user} ->
            conn
            |> put_flash(:info, gettext("Profile updated successfully"))
            |> redirect(to: ~p"/profile")

          {:error, _changeset} ->
            Uploads.delete_local_user_avatar_by_key(avatar_attrs["avatar_key"])

            conn
            |> put_flash(:error, gettext("Upload failed"))
            |> redirect(to: ~p"/profile")
        end

      {:error, :invalid_type} ->
        conn
        |> put_flash(:error, gettext("Only images are allowed"))
        |> redirect(to: ~p"/profile")

      {:error, :too_large} ->
        conn
        |> put_flash(:error, gettext("File is too large"))
        |> redirect(to: ~p"/profile")

      {:error, _reason} ->
        conn
        |> put_flash(:error, gettext("Upload failed"))
        |> redirect(to: ~p"/profile")
    end
  end
end
