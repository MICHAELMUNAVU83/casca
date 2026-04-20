defmodule CascaWeb.PageController do
  use CascaWeb, :controller

  def home(conn, _params) do
    # The home page is often custom made,
    # so skip the default app layout.
    render(conn, :home, layout: false)
  end

  def forbidden(conn, _params) do
    conn
    |> put_status(:forbidden)
    |> render(:forbidden)
  end
end
