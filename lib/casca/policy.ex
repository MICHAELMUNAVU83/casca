defmodule Casca.Policy do
  @moduledoc """
  Role-based permission matrix for Casca.

  Every route or action that must be guarded passes through `can?/2` (or
  `authorize/2` when an `{:ok, _} | {:error, :forbidden}` tuple is preferred).
  The matrix here is the single source of truth — routes and LiveViews must
  not hard-code role checks.
  """

  alias Casca.Accounts.User

  @type role :: :leadership | :general_manager | :site_manager | :accounts
  @type action :: atom()

  @roles [:leadership, :general_manager, :site_manager, :accounts]

  # Action -> list of roles allowed to perform that action.
  @matrix %{
    # Sites
    manage_sites: [:leadership, :general_manager],
    view_sites: [:leadership, :general_manager, :site_manager, :accounts],

    # Classifications (daily rates feed payroll — leadership only)
    manage_classifications: [:leadership],
    view_classifications: [:leadership, :general_manager, :accounts],

    # Employees
    manage_employees: [:leadership, :general_manager],
    view_employees: [:leadership, :general_manager, :site_manager, :accounts],

    # Attendance
    record_attendance: [:leadership, :general_manager, :site_manager],
    view_attendance: [:leadership, :general_manager, :site_manager, :accounts],

    # Payroll
    generate_payroll: [:leadership, :general_manager, :accounts],
    view_payroll: [:leadership, :general_manager, :accounts],
    approve_payroll: [:leadership],
    mark_payroll_paid: [:leadership, :accounts],

    # User/role admin
    manage_roles: [:leadership]
  }

  @doc "All known role atoms, in display order."
  def roles, do: @roles

  @doc "Human-readable label for a role."
  def role_label(:leadership), do: "Leadership"
  def role_label(:general_manager), do: "General Manager"
  def role_label(:site_manager), do: "Site Manager"
  def role_label(:accounts), do: "Accounts"

  @doc """
  Returns true if the user is allowed to perform the given action.

  A nil user (unauthenticated) is always denied — route-level auth should
  have caught this, but belt and braces.
  """
  @spec can?(User.t() | nil, action()) :: boolean()
  def can?(nil, _action), do: false

  def can?(%User{role: role}, action) do
    role in Map.get(@matrix, action, [])
  end

  @doc """
  Tuple form for controller/LiveView guards.

      with :ok <- Policy.authorize(user, :manage_employees) do ...
  """
  @spec authorize(User.t() | nil, action()) :: :ok | {:error, :forbidden}
  def authorize(user, action) do
    if can?(user, action), do: :ok, else: {:error, :forbidden}
  end

  @doc """
  True if the user holds any of the listed roles. Thin sugar for route
  guards that don't map cleanly onto a specific action yet.
  """
  @spec has_role?(User.t() | nil, [role()]) :: boolean()
  def has_role?(nil, _), do: false
  def has_role?(%User{role: role}, allowed) when is_list(allowed), do: role in allowed
end
