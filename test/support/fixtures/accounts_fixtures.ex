defmodule VibePhoenix.AccountsFixtures do
  @moduledoc false

  alias VibePhoenix.Accounts

  def unique_user_email do
    "user#{System.unique_integer([:positive])}@example.com"
  end

  def valid_user_password, do: "very-secure-password-123"

  def user_fixture(attrs \\ %{}) do
    {:ok, user} =
      attrs
      |> Enum.into(%{
        email: unique_user_email(),
        password: valid_user_password(),
        preferred_locale: "en",
        timezone: "Etc/UTC"
      })
      |> Accounts.register_user()

    user
  end
end
