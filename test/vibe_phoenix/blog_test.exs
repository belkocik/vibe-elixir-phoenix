defmodule VibePhoenix.BlogTest do
  use VibePhoenix.DataCase

  alias VibePhoenix.Blog

  import VibePhoenix.AccountsFixtures

  describe "posts" do
    alias VibePhoenix.Blog.Post

    import VibePhoenix.BlogFixtures

    @invalid_attrs %{title: nil, body: nil}

    test "list_posts/0 returns all posts" do
      post = post_fixture()
      posts = Blog.list_posts()
      assert Enum.map(posts, & &1.id) == [post.id]
    end

    test "get_post!/1 returns the post with given id" do
      post = post_fixture()
      fetched_post = Blog.get_post!(post.id)
      assert fetched_post.id == post.id
    end

    test "create_post/1 with valid data creates a post" do
      user = user_fixture()
      valid_attrs = %{title: "some title", body: "some body"}

      assert {:ok, %Post{} = post} = Blog.create_post_for_user(user, valid_attrs)
      assert post.title == "some title"
      assert post.body == "some body"
      assert post.user_id == user.id
    end

    test "create_post/1 with invalid data returns error changeset" do
      user = user_fixture()
      assert {:error, %Ecto.Changeset{}} = Blog.create_post_for_user(user, @invalid_attrs)
    end

    test "update_post/2 with valid data updates the post" do
      post = post_fixture()
      update_attrs = %{title: "some updated title", body: "some updated body"}

      assert {:ok, %Post{} = post} = Blog.update_post(post, update_attrs)
      assert post.title == "some updated title"
      assert post.body == "some updated body"
    end

    test "update_post/2 with invalid data returns error changeset" do
      post = post_fixture()
      assert {:error, %Ecto.Changeset{}} = Blog.update_post(post, @invalid_attrs)
      reloaded_post = Blog.get_post!(post.id)
      assert reloaded_post.id == post.id
      assert reloaded_post.title == post.title
      assert reloaded_post.body == post.body
    end

    test "delete_post/1 deletes the post" do
      post = post_fixture()
      assert {:ok, %Post{}} = Blog.delete_post(post)
      assert_raise Ecto.NoResultsError, fn -> Blog.get_post!(post.id) end
    end

    test "change_post/1 returns a post changeset" do
      post = post_fixture()
      assert %Ecto.Changeset{} = Blog.change_post(post)
    end

    test "list_feed_posts/2 returns all and following posts" do
      follower = user_fixture()
      followed_user = user_fixture()
      other_user = user_fixture()

      followed_post = post_fixture(%{user: followed_user, title: "followed"})
      other_post = post_fixture(%{user: other_user, title: "other"})

      all_posts = Blog.list_feed_posts(follower, :all)
      assert Enum.any?(all_posts, &(&1.id == followed_post.id))
      assert Enum.any?(all_posts, &(&1.id == other_post.id))

      assert {:ok, _} = VibePhoenix.Accounts.follow_user(follower, followed_user)

      following_posts = Blog.list_feed_posts(follower, :following)
      assert Enum.any?(following_posts, &(&1.id == followed_post.id))
      refute Enum.any?(following_posts, &(&1.id == other_post.id))
    end

    test "list_feed_posts/3 formats timestamp according to locale" do
      user = user_fixture(%{timezone: "Europe/Warsaw"})
      post = post_fixture(%{user: user, title: "locale-format-post"})

      post_en =
        user
        |> Blog.list_feed_posts(:all, "en")
        |> Enum.find(&(&1.id == post.id))

      post_pl =
        user
        |> Blog.list_feed_posts(:all, "pl")
        |> Enum.find(&(&1.id == post.id))

      assert is_binary(post_en.inserted_at_local)
      assert post_en.inserted_at_local =~ ~r/^\d{4}-\d{2}-\d{2} \d{2}:\d{2}$/

      assert is_binary(post_pl.inserted_at_local)
      assert post_pl.inserted_at_local =~ ~r/^\d{2}\.\d{2}\.\d{4} \d{2}:\d{2}$/
    end
  end
end
