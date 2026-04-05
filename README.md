# VibePhoenix

To start your Phoenix server:

* Prepare local env file: `cp .env-example .env`
* Start PostgreSQL 18: `docker compose -f compose.yml up -d db`
* Run `mix setup` to install and setup dependencies
* Start Phoenix endpoint with `mix phx.server` or inside IEx with `iex -S mix phx.server`

Now you can visit [`localhost:4000`](http://localhost:4000) from your browser.

## Database (PostgreSQL 18)

The app uses PostgreSQL and ENV-based configuration.

Default local credentials (from `.env-example`):

* host: `localhost`
* port: `5432`
* user: `postgres`
* password: `postgres`
* database: `vibe_phoenix_dev`

Useful commands:

* start db: `docker compose -f compose.yml up -d db`
* stop db: `docker compose -f compose.yml down`
* create + migrate: `mix ecto.create && mix ecto.migrate`

Phoenix does not load `.env` automatically by itself. If you want `mix` commands to use values from `.env` in your shell session, export them first, for example:

* `set -a; source .env; set +a`

## CRUD LiveView (Post)

The app includes a simple CRUD implemented with Phoenix LiveView:

* List posts: [`/posts`](http://localhost:4000/posts)
* Create post: [`/posts/new`](http://localhost:4000/posts/new)
* Show post: `/posts/:id`
* Edit post: `/posts/:id/edit`

## LiveView Avatar Upload (Local + Signed Link)

Posts support avatar upload using built-in LiveView uploads:

* Upload progress
* Validation (file type + max size)
* Drag & drop
* Local file storage (on the VPS where Phoenix runs)
* Temporary signed link to view the uploaded avatar

Implementation details:

* Local files are stored in `priv/uploads/posts/`
* Avatars are served through `GET /uploads/posts/:id/avatar?token=...`
* Token is signed with `Phoenix.Token` and expires (temporary URL)

## Telemetry (`:telemetry_metrics` and `:telemetry_poller`)

Custom telemetry was added for Blog CRUD:

* Event `[:vibe_phoenix, :blog, :post, :operation]` with metadata:
  * `:action` (`:get`, `:create`, `:update`, `:delete`)
  * `:status` (`:ok`, `:error`)
* Event `[:vibe_phoenix, :blog, :post, :list]` with measurement `:count`

Periodic polling via `:telemetry_poller` emits:

* Event `[:vibe_phoenix, :blog, :posts]` with measurement `:total` (current posts count)

You can inspect metrics in LiveDashboard:

* [`/dev/dashboard/metrics`](http://localhost:4000/dev/dashboard/metrics)

Ready to run in production? Please [check our deployment guides](https://hexdocs.pm/phoenix/deployment.html).

## Learn more

* Official website: https://www.phoenixframework.org/
* Guides: https://hexdocs.pm/phoenix/overview.html
* Docs: https://hexdocs.pm/phoenix
* Forum: https://elixirforum.com/c/phoenix-forum
* Source: https://github.com/phoenixframework/phoenix
