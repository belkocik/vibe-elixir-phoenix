defmodule VibePhoenixWeb.ErrorJSONTest do
  use VibePhoenixWeb.ConnCase, async: true

  test "renders 404" do
    assert VibePhoenixWeb.ErrorJSON.render("404.json", %{}) == %{errors: %{detail: "Not Found"}}
  end

  test "renders 500" do
    assert VibePhoenixWeb.ErrorJSON.render("500.json", %{}) ==
             %{errors: %{detail: "Internal Server Error"}}
  end

  test "renders localized messages for polish locale" do
    Gettext.put_locale(VibePhoenixWeb.Gettext, "pl")

    assert VibePhoenixWeb.ErrorJSON.render("404.json", %{}) == %{
             errors: %{detail: "Nie znaleziono"}
           }

    assert VibePhoenixWeb.ErrorJSON.render("500.json", %{}) == %{
             errors: %{detail: "Wewnętrzny błąd serwera"}
           }
  end
end
