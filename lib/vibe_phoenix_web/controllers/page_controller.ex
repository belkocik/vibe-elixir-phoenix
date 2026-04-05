defmodule VibePhoenixWeb.PageController do
  use VibePhoenixWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
