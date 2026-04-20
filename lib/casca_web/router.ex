defmodule CascaWeb.Router do
  use CascaWeb, :router

  import CascaWeb.UserAuth

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {CascaWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :fetch_current_user
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", CascaWeb do
    pipe_through :browser

    get "/", PageController, :home
    get "/forbidden", PageController, :forbidden
  end

  # Other scopes may use custom stacks.
  # scope "/api", CascaWeb do
  #   pipe_through :api
  # end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:casca, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: CascaWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end

  ## Authentication routes

  scope "/", CascaWeb do
    pipe_through [:browser, :redirect_if_user_is_authenticated]

    live_session :redirect_if_user_is_authenticated,
      on_mount: [{CascaWeb.UserAuth, :redirect_if_user_is_authenticated}] do
      live "/users/register", UserRegistrationLive, :new
      live "/users/log_in", UserLoginLive, :new
      live "/users/reset_password", UserForgotPasswordLive, :new
      live "/users/reset_password/:token", UserResetPasswordLive, :edit
    end

    post "/users/log_in", UserSessionController, :create
  end

  scope "/", CascaWeb do
    pipe_through [:browser, :require_authenticated_user]

    live_session :require_authenticated_user,
      on_mount: [{CascaWeb.UserAuth, :ensure_authenticated}] do
      live "/users/settings", UserSettingsLive, :edit
      live "/users/settings/confirm_email/:token", UserSettingsLive, :confirm_email
    end

    live_session :sites,
      on_mount: [
        {CascaWeb.UserAuth, :ensure_authenticated},
        {CascaWeb.UserAuth, {:require_role, :manage_sites}}
      ] do
      live "/sites", SiteLive.Index, :index
      live "/sites/new", SiteLive.Index, :new
      live "/sites/:id/edit", SiteLive.Index, :edit
    end

    live_session :classifications,
      on_mount: [
        {CascaWeb.UserAuth, :ensure_authenticated},
        {CascaWeb.UserAuth, {:require_role, :manage_classifications}}
      ] do
      live "/classifications", ClassificationLive.Index, :index
      live "/classifications/new", ClassificationLive.Index, :new
    end

    live_session :employees,
      on_mount: [
        {CascaWeb.UserAuth, :ensure_authenticated},
        {CascaWeb.UserAuth, {:require_role, :manage_employees}}
      ] do
      live "/employees", EmployeeLive.Index, :index
      live "/employees/new", EmployeeLive.Index, :new
      live "/employees/:id", EmployeeLive.Show, :show
    end

    live_session :attendance_record,
      on_mount: [
        {CascaWeb.UserAuth, :ensure_authenticated},
        {CascaWeb.UserAuth, {:require_role, :record_attendance}}
      ] do
      live "/attendance", AttendanceLive.Index, :index
    end

    live_session :attendance_history,
      on_mount: [
        {CascaWeb.UserAuth, :ensure_authenticated},
        {CascaWeb.UserAuth, {:require_role, :view_attendance}}
      ] do
      live "/attendance/history", AttendanceLive.History, :index
    end
  end

  scope "/", CascaWeb do
    pipe_through [:browser]

    delete "/users/log_out", UserSessionController, :delete

    live_session :current_user,
      on_mount: [{CascaWeb.UserAuth, :mount_current_user}] do
      live "/users/confirm/:token", UserConfirmationLive, :edit
      live "/users/confirm", UserConfirmationInstructionsLive, :new
    end
  end
end
