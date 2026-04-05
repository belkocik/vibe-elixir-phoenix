defmodule VibePhoenix.Accounts.User do
  use Ecto.Schema
  import Ecto.Changeset

  alias VibePhoenixWeb.I18n
  alias VibePhoenix.Blog.Post
  alias VibePhoenix.Accounts.UserFollow

  schema "users" do
    field :email, :string
    field :password, :string, virtual: true, redact: true
    field :hashed_password, :string, redact: true
    field :preferred_locale, :string, default: I18n.default_locale()
    field :timezone, :string, default: "Etc/UTC"
    field :avatar_key, :string
    field :avatar_content_type, :string
    field :avatar_original_name, :string

    has_many :posts, Post
    has_many :following_relationships, UserFollow, foreign_key: :follower_id
    has_many :follower_relationships, UserFollow, foreign_key: :followed_id

    timestamps(type: :utc_datetime)
  end

  def registration_changeset(user, attrs) do
    user
    |> cast(attrs, [:email, :password, :preferred_locale, :timezone])
    |> put_timezone_default()
    |> validate_required([:email, :password, :preferred_locale])
    |> validate_format(:email, ~r/^[^\s]+@[^\s]+$/, message: "must have the @ sign and no spaces")
    |> validate_length(:email, max: 160)
    |> validate_length(:password, min: 8, max: 72)
    |> validate_inclusion(:preferred_locale, I18n.supported_locales())
    |> validate_timezone()
    |> unique_constraint(:email)
    |> maybe_hash_password()
  end

  def profile_changeset(user, attrs) do
    user
    |> cast(attrs, [:preferred_locale, :timezone])
    |> validate_required([:preferred_locale, :timezone])
    |> validate_inclusion(:preferred_locale, I18n.supported_locales())
    |> validate_timezone()
  end

  def avatar_changeset(user, attrs) do
    user
    |> change()
    |> maybe_put_avatar_field(attrs, :avatar_key)
    |> maybe_put_avatar_field(attrs, :avatar_content_type)
    |> maybe_put_avatar_field(attrs, :avatar_original_name)
    |> validate_length(:avatar_key, max: 255)
    |> validate_length(:avatar_original_name, max: 255)
    |> validate_avatar_content_type()
  end

  def valid_password?(%__MODULE__{hashed_password: hashed_password}, password)
      when is_binary(hashed_password) and byte_size(password) > 0 do
    Bcrypt.verify_pass(password, hashed_password)
  end

  def valid_password?(_user, _password) do
    Bcrypt.no_user_verify()
    false
  end

  defp maybe_hash_password(changeset) do
    password = get_change(changeset, :password)

    if is_binary(password) and changeset.valid? do
      changeset
      |> put_change(:hashed_password, Bcrypt.hash_pwd_salt(password))
      |> delete_change(:password)
    else
      changeset
    end
  end

  defp put_timezone_default(changeset) do
    case get_field(changeset, :timezone) do
      timezone when is_binary(timezone) and timezone != "" -> changeset
      _ -> put_change(changeset, :timezone, "Etc/UTC")
    end
  end

  defp validate_timezone(changeset) do
    validate_change(changeset, :timezone, fn :timezone, timezone ->
      if valid_timezone?(timezone), do: [], else: [timezone: "is invalid"]
    end)
  end

  defp validate_avatar_content_type(changeset) do
    validate_change(changeset, :avatar_content_type, fn :avatar_content_type, value ->
      if is_nil(value) or value in ["image/jpeg", "image/png", "image/webp", "image/gif"] do
        []
      else
        [avatar_content_type: "is invalid"]
      end
    end)
  end

  defp maybe_put_avatar_field(changeset, attrs, field) do
    case fetch_attr(attrs, field) do
      {:ok, value} -> put_change(changeset, field, value)
      :error -> changeset
    end
  end

  defp fetch_attr(attrs, field) when is_atom(field) do
    cond do
      Map.has_key?(attrs, field) ->
        {:ok, Map.get(attrs, field)}

      Map.has_key?(attrs, Atom.to_string(field)) ->
        {:ok, Map.get(attrs, Atom.to_string(field))}

      true ->
        :error
    end
  end

  defp valid_timezone?(timezone) when is_binary(timezone) do
    String.length(timezone) <= 64 and
      Regex.match?(~r/^(UTC|[A-Za-z][A-Za-z0-9_+\-]*(?:\/[A-Za-z0-9_+\-]+)+)$/, timezone)
  end

  defp valid_timezone?(_), do: false
end
