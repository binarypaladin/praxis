defmodule Praxis.Guards do
  @moduledoc """
  Extra guards.
  """

  @doc """
  Works like an `if` in a guard.

  ## Examples

      iex> is_truthy(true)
      true

      iex> is_truthy(1)
      true

      iex> is_truthy(false)
      false

      iex> is_truthy(nil)
      false
  """
  defguard is_truthy(term) when term not in [nil, false]
end
