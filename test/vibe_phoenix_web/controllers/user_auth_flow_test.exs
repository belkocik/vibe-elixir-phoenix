defmodule VibePhoenixWeb.UserAuthFlowTest do
  use VibePhoenixWeb.ConnCase, async: true

  import VibePhoenix.AccountsFixtures

  test "user can register, gets session and jwt cookie", %{conn: conn} do
    email = unique_user_email()

    conn =
      post(conn, ~p"/users/register",
        user: %{
          email: email,
          password: valid_user_password(),
          preferred_locale: "pl",
          timezone: "Europe/Warsaw"
        }
      )

    assert redirected_to(conn) == ~p"/feed"
    assert get_session(conn, :user_id)

    jwt_cookie = conn.resp_cookies["_vibe_phoenix_user_jwt"]
    assert jwt_cookie
    assert jwt_cookie.http_only
    assert jwt_cookie.same_site == "Lax"
  end

  test "profile requires authentication", %{conn: conn} do
    conn = get(conn, ~p"/profile")

    assert redirected_to(conn) == ~p"/users/log_in"
  end

  test "login and registration forms disable native browser validation", %{conn: conn} do
    login_html =
      conn
      |> get(~p"/users/log_in")
      |> html_response(200)

    assert login_html =~ "id=\"login-form\""
    assert login_html =~ "novalidate"

    registration_html =
      conn
      |> get(~p"/users/register")
      |> html_response(200)

    assert registration_html =~ "id=\"registration-form\""
    assert registration_html =~ "novalidate"
  end

  test "login shows backend validation errors inline", %{conn: conn} do
    conn = post(conn, ~p"/users/log_in", user: %{"email" => "", "password" => ""})
    html = html_response(conn, 200)

    assert html =~ "can&#39;t be blank"
  end

  test "user can log in and see profile", %{conn: conn} do
    user = user_fixture()

    conn =
      post(conn, ~p"/users/log_in", user: %{email: user.email, password: valid_user_password()})

    assert redirected_to(conn) == ~p"/feed"

    conn =
      conn
      |> recycle()
      |> get(~p"/profile")

    html = html_response(conn, 200)
    assert html =~ "Your Profile"
    assert html =~ user.email
    assert html =~ "Etc/UTC"
  end

  test "jwt cookie keeps user authenticated without session", %{conn: conn} do
    user = user_fixture()

    conn =
      post(conn, ~p"/users/log_in", user: %{email: user.email, password: valid_user_password()})

    jwt_cookie = conn.resp_cookies["_vibe_phoenix_user_jwt"].value

    conn =
      Phoenix.ConnTest.build_conn()
      |> put_req_cookie("_vibe_phoenix_user_jwt", jwt_cookie)
      |> get(~p"/profile")

    assert html_response(conn, 200) =~ user.email
  end

  test "user can update profile preferences", %{conn: conn} do
    user = user_fixture()

    conn =
      post(conn, ~p"/users/log_in", user: %{email: user.email, password: valid_user_password()})

    conn =
      conn
      |> recycle()
      |> put(~p"/profile",
        user: %{
          preferred_locale: "pl"
        }
      )

    assert redirected_to(conn) == ~p"/profile"

    conn =
      conn
      |> recycle()
      |> get(~p"/profile")

    html = html_response(conn, 200)
    assert html =~ "Etc/UTC"
    assert html =~ "pl"
    assert html =~ ~s(lang="pl")
  end

  test "browser timezone endpoint updates timezone", %{conn: conn} do
    user = user_fixture()

    conn =
      post(conn, ~p"/users/log_in", user: %{email: user.email, password: valid_user_password()})

    conn =
      conn
      |> recycle()
      |> put(~p"/profile/timezone", %{timezone: "Europe/Warsaw"})

    assert json_response(conn, 200)["timezone"] == "Europe/Warsaw"
  end

  test "user can upload avatar from profile", %{conn: conn} do
    user = user_fixture()
    upload_path = Path.join(System.tmp_dir!(), "avatar-#{System.unique_integer([:positive])}.png")
    File.write!(upload_path, <<137, 80, 78, 71, 13, 10, 26, 10>>)

    conn =
      post(conn, ~p"/users/log_in", user: %{email: user.email, password: valid_user_password()})

    conn =
      conn
      |> recycle()
      |> post(~p"/profile/avatar", %{
        "user" => %{
          "avatar" => %Plug.Upload{
            path: upload_path,
            filename: "avatar.png",
            content_type: "image/png"
          }
        }
      })

    assert redirected_to(conn) == ~p"/profile"

    conn =
      conn
      |> recycle()
      |> get(~p"/profile")

    html = html_response(conn, 200)
    assert html =~ "/uploads/users/#{user.id}/avatar?token="
  end
end
