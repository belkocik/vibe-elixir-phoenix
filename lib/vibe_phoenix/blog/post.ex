defmodule VibePhoenix.Blog.Post do
  use Ecto.Schema
  import Ecto.Changeset

  alias VibePhoenix.Accounts.User

  schema "posts" do
    field :title, :string
    field :body, :string
    field :inserted_at_local, :string, virtual: true
    belongs_to :user, User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(post, attrs) do
    post
    |> cast(attrs, [:title, :body])
    |> validate_required([:title, :body])
  end
end
