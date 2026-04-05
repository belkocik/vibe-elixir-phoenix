defmodule VibePhoenixWeb.ErrorHTMLTest do
  use VibePhoenixWeb.ConnCase, async: true

  # Bring render_to_string/4 for testing custom views
  import Phoenix.Template, only: [render_to_string: 4]

  test "renders 404.html" do
    assert render_to_string(VibePhoenixWeb.ErrorHTML, "404", "html", []) == "Not Found"
  end

  test "renders 500.html" do
    assert render_to_string(VibePhoenixWeb.ErrorHTML, "500", "html", []) ==
             "Internal Server Error"
  end

  test "renders localized messages for polish locale" do
    Gettext.put_locale(VibePhoenixWeb.Gettext, "pl")

    assert render_to_string(VibePhoenixWeb.ErrorHTML, "404", "html", []) == "Nie znaleziono"

    assert render_to_string(VibePhoenixWeb.ErrorHTML, "500", "html", []) ==
             "Wewnętrzny błąd serwera"
  end
end
