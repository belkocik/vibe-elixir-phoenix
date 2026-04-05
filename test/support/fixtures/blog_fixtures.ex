defmodule VibePhoenix.BlogFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `VibePhoenix.Blog` context.
  """
  import VibePhoenix.AccountsFixtures

  @doc """
  Generate a post.
  """
  def post_fixture(attrs \\ %{}) do
    attrs_map = Enum.into(attrs, %{})

    user =
      case Map.get(attrs_map, :user) || Map.get(attrs_map, "user") do
        %{} = existing_user -> existing_user
        _ -> user_fixture()
      end

    attrs_without_user =
      attrs_map
      |> Map.delete(:user)
      |> Map.delete("user")

    {:ok, post} =
      attrs_without_user
      |> Enum.into(%{
        body: "some body",
        title: "some title"
      })
      |> then(&VibePhoenix.Blog.create_post_for_user(user, &1))

    post
  end
end
