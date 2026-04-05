defmodule VibePhoenixWeb.Router do
  use VibePhoenixWeb, :router
  import VibePhoenixWeb.UserAuth

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_current_user
    plug VibePhoenixWeb.Plugs.Locale
    plug :fetch_live_flash
    plug :put_root_layout, html: {VibePhoenixWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :redirect_if_authenticated do
    plug :redirect_if_user_is_authenticated
  end

  pipeline :require_authenticated do
    plug :require_authenticated_user
  end

  pipeline :api do
    plug :accepts, ["json"]
    plug VibePhoenixWeb.Plugs.Locale, from_session: false
  end

  scope "/", VibePhoenixWeb do
    pipe_through :browser

    get "/locale/:locale", LocaleController, :update
    get "/uploads/users/:id/avatar", UploadController, :user_avatar
  end

  scope "/", VibePhoenixWeb do
    pipe_through [:browser, :redirect_if_authenticated]

    get "/", UserSessionController, :new
    get "/users/register", UserRegistrationController, :new
    post "/users/register", UserRegistrationController, :create
    get "/users/log_in", UserSessionController, :new
    post "/users/log_in", UserSessionController, :create
  end

  scope "/", VibePhoenixWeb do
    pipe_through [:browser, :require_authenticated]

    live_session :authenticated,
      on_mount: [
        {VibePhoenixWeb.Live.UserAuth, :ensure_authenticated},
        {VibePhoenixWeb.Live.Locale, :default}
      ] do
      live "/feed", PostLive.Index, :index
      live "/posts", PostLive.Index, :index
      live "/posts/new", PostLive.Form, :new
      live "/posts/:id", PostLive.Show, :show
      live "/posts/:id/edit", PostLive.Form, :edit
    end

    get "/profile", UserProfileController, :show
    put "/profile", UserProfileController, :update
    post "/profile/avatar", UserProfileController, :upload_avatar
    put "/profile/timezone", UserProfileController, :sync_timezone
    delete "/users/log_out", UserSessionController, :delete
  end

  # Other scopes may use custom stacks.
  # scope "/api", VibePhoenixWeb do
  #   pipe_through :api
  # end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:vibe_phoenix, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: VibePhoenixWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
