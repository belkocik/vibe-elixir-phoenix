defmodule VibePhoenixWeb.PageControllerTest do
  use VibePhoenixWeb.ConnCase

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")

    html = html_response(conn, 200)
    assert html =~ "login-form"
    assert html =~ "Sign in"
  end

  test "switches locale and persists it in session", %{conn: conn} do
    conn = get(conn, ~p"/locale/pl?return_to=/")
    assert redirected_to(conn) == "/"

    conn = get(recycle(conn), ~p"/")
    assert html_response(conn, 200) =~ ~s(lang="pl")
  end
end
