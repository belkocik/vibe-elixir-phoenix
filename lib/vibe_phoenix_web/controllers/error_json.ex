defmodule VibePhoenixWeb.ErrorJSON do
  @moduledoc """
  This module is invoked by your endpoint in case of errors on JSON requests.

  See config/config.exs.
  """
  use Gettext, backend: VibePhoenixWeb.Gettext

  # If you want to customize a particular status code,
  # you may add your own clauses, such as:
  #
  # def render("500.json", _assigns) do
  #   %{errors: %{detail: "Internal Server Error"}}
  # end

  # By default, Phoenix returns the status message from
  # the template name. For example, "404.json" becomes
  # "Not Found".
  def render(template, _assigns) do
    %{errors: %{detail: status_message(template)}}
  end

  defp status_message("404.json"), do: gettext("Not Found")
  defp status_message("500.json"), do: gettext("Internal Server Error")

  defp status_message(template),
    do: Phoenix.Controller.status_message_from_template(template)
end
