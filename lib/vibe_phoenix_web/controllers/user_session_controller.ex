defmodule VibePhoenixWeb.UserSessionController do
  use VibePhoenixWeb, :controller

  alias Ecto.Changeset
  import VibePhoenixWeb.UserAuth

  alias VibePhoenix.Accounts
  alias VibePhoenixWeb.UserAuth

  plug :redirect_if_user_is_authenticated when action in [:new, :create]

  def new(conn, _params) do
    render(conn, :new, form: Phoenix.Component.to_form(login_changeset(), as: :user))
  end

  def create(conn, %{"user" => user_params}) do
    changeset = login_changeset(user_params)

    if changeset.valid? do
      email = Changeset.get_field(changeset, :email, "")
      password = Changeset.get_field(changeset, :password, "")

      case Accounts.authenticate_user(email, password) do
        {:ok, user} ->
          conn
          |> UserAuth.log_in_user(user)
          |> put_flash(:info, gettext("Signed in successfully"))
          |> redirect(to: ~p"/feed")

        {:error, :invalid_credentials} ->
          changeset =
            changeset
            |> Changeset.add_error(:email, gettext("Invalid email or password"))
            |> Map.put(:action, :validate)

          render(conn, :new, form: Phoenix.Component.to_form(changeset, as: :user))
      end
    else
      render(conn, :new,
        form: Phoenix.Component.to_form(Map.put(changeset, :action, :validate), as: :user)
      )
    end
  end

  def delete(conn, _params) do
    conn
    |> UserAuth.log_out_user()
    |> put_flash(:info, gettext("Signed out successfully"))
    |> redirect(to: ~p"/")
  end

  defp login_changeset(attrs \\ %{}) do
    {%{}, %{email: :string, password: :string}}
    |> Changeset.cast(attrs, [:email, :password])
    |> Changeset.validate_required([:email, :password])
  end
end
