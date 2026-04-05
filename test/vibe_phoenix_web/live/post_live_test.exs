defmodule VibePhoenixWeb.PostLiveTest do
  use VibePhoenixWeb.ConnCase

  import Phoenix.LiveViewTest
  import VibePhoenix.AccountsFixtures
  import VibePhoenix.BlogFixtures

  alias VibePhoenix.Accounts
  alias VibePhoenix.Blog

  @create_attrs %{title: "some title", body: "some body"}
  @update_attrs %{title: "some updated title", body: "some updated body"}
  @invalid_attrs %{title: nil, body: nil}

  defp log_in(conn, user) do
    conn
    |> post(~p"/users/log_in", user: %{email: user.email, password: valid_user_password()})
    |> recycle()
  end

  describe "Feed" do
    test "requires authentication", %{conn: conn} do
      assert {:error, {:redirect, %{to: "/users/log_in"}}} = live(conn, ~p"/feed")
    end

    test "lists all posts and filters followed users", %{conn: conn} do
      current_user = user_fixture()
      followed_author = user_fixture()
      other_author = user_fixture()

      followed_post = post_fixture(%{user: followed_author, title: "followed-title"})
      other_post = post_fixture(%{user: other_author, title: "other-title"})

      conn = log_in(conn, current_user)

      {:ok, view, html} = live(conn, ~p"/feed")

      assert html =~ "Feed"
      assert html =~ followed_post.title
      assert html =~ other_post.title

      assert view
             |> element("#posts-#{followed_post.id} button", "Follow")
             |> render_click()

      assert has_element?(view, "#posts-#{followed_post.id} button", "Unfollow")

      assert view
             |> element("#feed-filters a", "Following")
             |> render_click()

      html = render(view)
      assert html =~ followed_post.title
      refute html =~ other_post.title
    end

    test "saves new post for logged in user", %{conn: conn} do
      user = user_fixture()
      conn = log_in(conn, user)

      {:ok, form_live, _html} = live(conn, ~p"/posts/new")

      assert render(form_live) =~ "New Post"

      assert form_live
             |> form("#post-form", post: @invalid_attrs)
             |> render_change() =~ "can&#39;t be blank"

      assert {:ok, feed_live, _html} =
               form_live
               |> form("#post-form", post: @create_attrs)
               |> render_submit()
               |> follow_redirect(conn, ~p"/feed")

      html = render(feed_live)
      assert html =~ "Post created successfully"
      assert html =~ "some title"
      assert html =~ user.email
    end
  end

  describe "Show and Edit" do
    test "displays post and allows owner to edit", %{conn: conn} do
      owner = user_fixture()
      post = post_fixture(%{user: owner})
      conn = log_in(conn, owner)

      {:ok, show_live, html} = live(conn, ~p"/posts/#{post}")

      assert html =~ "Show Post"
      assert html =~ post.title
      assert has_element?(show_live, "a", "Edit post")

      assert {:ok, form_live, _} =
               show_live
               |> element("a", "Edit post")
               |> render_click()
               |> follow_redirect(conn, ~p"/posts/#{post}/edit?return_to=show")

      {:ok, updated_show_live, _html} =
        form_live
        |> form("#post-form", post: @update_attrs)
        |> render_submit()
        |> follow_redirect(conn, ~p"/posts/#{post}")

      assert render(updated_show_live) =~ "some updated title"
    end

    test "hides edit button for non-owner", %{conn: conn} do
      viewer = user_fixture()
      owner = user_fixture()
      post = post_fixture(%{user: owner})

      conn = log_in(conn, viewer)
      {:ok, show_live, _html} = live(conn, ~p"/posts/#{post}")

      refute has_element?(show_live, "a", "Edit post")
      refute has_element?(show_live, "#show-delete-post-button")
    end

    test "non-owner is redirected from edit page", %{conn: conn} do
      viewer = user_fixture()
      owner = user_fixture()
      post = post_fixture(%{user: owner})

      conn = log_in(conn, viewer)
      assert {:error, {:live_redirect, %{to: "/feed"}}} = live(conn, ~p"/posts/#{post}/edit")
    end

    test "feed updates between open tabs", %{conn: conn} do
      author = user_fixture()
      conn = log_in(conn, author)

      {:ok, feed_1, _html} = live(conn, ~p"/feed")
      {:ok, feed_2, _html} = live(conn, ~p"/feed")

      assert {:ok, form_live, _html} =
               feed_1
               |> element("#feed-create-post-button")
               |> render_click()
               |> follow_redirect(conn, ~p"/posts/new")

      new_title = "post-live-sync"

      assert {:ok, _feed_1, _html} =
               form_live
               |> form("#post-form", post: %{title: new_title, body: "body-live-sync"})
               |> render_submit()
               |> follow_redirect(conn, ~p"/feed")

      _ = :sys.get_state(feed_2.pid)
      assert render(feed_2) =~ new_title
    end

    test "owner can delete post from show", %{conn: conn} do
      owner = user_fixture()
      post = post_fixture(%{user: owner, title: "to-delete-from-show"})
      conn = log_in(conn, owner)

      {:ok, show_live, _html} = live(conn, ~p"/posts/#{post}")
      assert has_element?(show_live, "#show-delete-post-button")

      show_live
      |> element("#show-delete-post-button")
      |> render_click()

      assert has_element?(show_live, "#show-delete-post-modal")

      assert {:ok, feed_live, _html} =
               show_live
               |> element("#show-confirm-delete-post-button")
               |> render_click()
               |> follow_redirect(conn, ~p"/feed")

      assert render(feed_live) =~ "Post deleted successfully"
      assert_raise Ecto.NoResultsError, fn -> Blog.get_post!(post.id) end
    end

    test "owner can delete post from edit", %{conn: conn} do
      owner = user_fixture()
      post = post_fixture(%{user: owner, title: "to-delete-from-edit"})
      conn = log_in(conn, owner)

      {:ok, edit_live, _html} = live(conn, ~p"/posts/#{post}/edit")
      assert has_element?(edit_live, "#edit-delete-post-button")

      edit_live
      |> element("#edit-delete-post-button")
      |> render_click()

      assert has_element?(edit_live, "#edit-delete-post-modal")

      assert {:ok, feed_live, _html} =
               edit_live
               |> element("#edit-confirm-delete-post-button")
               |> render_click()
               |> follow_redirect(conn, ~p"/feed")

      assert render(feed_live) =~ "Post deleted successfully"
      assert_raise Ecto.NoResultsError, fn -> Blog.get_post!(post.id) end
    end

    test "following filter shows only followed author posts", %{conn: conn} do
      user = user_fixture()
      author = user_fixture()
      other = user_fixture()

      post_fixture(%{user: author, title: "author-post"})
      post_fixture(%{user: other, title: "other-post"})

      assert {:ok, _} = Accounts.follow_user(user, author)

      conn = log_in(conn, user)
      {:ok, view, _html} = live(conn, ~p"/feed?filter=following")

      html = render(view)
      assert html =~ "author-post"
      refute html =~ "other-post"
    end
  end
end
