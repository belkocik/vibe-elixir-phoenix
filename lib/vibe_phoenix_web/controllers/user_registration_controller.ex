defmodule VibePhoenixWeb.UserRegistrationController do
  use VibePhoenixWeb, :controller

  import VibePhoenixWeb.UserAuth

  alias VibePhoenix.Accounts
  alias VibePhoenix.Accounts.User
  alias VibePhoenixWeb.I18n
  alias VibePhoenixWeb.UserAuth

  plug :redirect_if_user_is_authenticated when action in [:new, :create]

  def new(conn, _params) do
    changeset =
      Accounts.change_user_registration(%User{}, %{
        "preferred_locale" => conn.assigns[:locale] || I18n.default_locale()
      })

    render(conn, :new,
      form: Phoenix.Component.to_form(changeset),
      locale_options: locale_options()
    )
  end

  def create(conn, %{"user" => user_params}) do
    case Accounts.register_user(user_params) do
      {:ok, user} ->
        conn
        |> UserAuth.log_in_user(user)
        |> put_flash(:info, gettext("Account created successfully"))
        |> redirect(to: ~p"/feed")

      {:error, changeset} ->
        render(conn, :new,
          form: Phoenix.Component.to_form(changeset),
          locale_options: locale_options()
        )
    end
  end

  defp locale_options do
    Enum.map(I18n.supported_locales(), fn locale ->
      {I18n.locale_label(locale), locale}
    end)
  end
end
