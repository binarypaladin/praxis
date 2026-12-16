defmodule Praxis.Util do
  @moduledoc """
  Utility helper functions.

  Functions should be named with importing in mind.
  """

  @doc """
  Converts strings to atoms via `String.to_existing_atom/1` or returns an atom
  if given. This is handy when converting keys from trusted files or serialized
  data.

  ## Examples

      iex> maybe_atomize(:name)
      :name

      iex> maybe_atomize("name")
      :name
  """
  @spec maybe_atomize(atom() | String.t()) :: atom()
  def maybe_atomize(<<string::binary>>), do: String.to_existing_atom(string)
  def maybe_atomize(atom) when is_atom(atom), do: atom
end
