defmodule VibePhoenixWeb.I18n do
  @moduledoc false

  @supported_locales ~w(en pl)
  @default_locale "en"

  def supported_locales, do: @supported_locales
  def default_locale, do: @default_locale

  def locale_label("en"), do: "English"
  def locale_label("pl"), do: "Polski"

  def normalize_locale(locale) when is_binary(locale) do
    locale
    |> String.downcase()
    |> String.replace("_", "-")
    |> String.split("-", parts: 2)
    |> List.first()
    |> case do
      normalized when normalized in @supported_locales -> normalized
      _ -> nil
    end
  end

  def normalize_locale(_), do: nil

  def locale_from_accept_language(nil), do: nil

  def locale_from_accept_language(header) when is_binary(header) do
    header
    |> String.split(",")
    |> Enum.map(&String.trim/1)
    |> Enum.map(fn part ->
      part
      |> String.split(";", parts: 2)
      |> List.first()
      |> normalize_locale()
    end)
    |> Enum.find(& &1)
  end

  def resolve_locale(options) when is_map(options) do
    Map.get(options, :param_locale) ||
      Map.get(options, :session_locale) ||
      Map.get(options, :user_locale) ||
      Map.get(options, :connect_locale) ||
      locale_from_accept_language(Map.get(options, :accept_language)) ||
      @default_locale
  end
end
