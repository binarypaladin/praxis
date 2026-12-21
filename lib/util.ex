defmodule Praxis.Util do
  @moduledoc """
  Utility helper functions.

  Functions should be named with importing in mind.
  """

  @doc """
  At some point, `!!term` to force something a boolean value became frowned
  upon. Use this instead if you're working around something like `Credo`.

  ## Examples

      iex> bool(1)
      true

      iex> bool(false)
      false

      iex> bool(nil)
      false

      iex> bool("FALSE")
      true
  """
  @spec bool(term()) :: boolean()
  def bool(false), do: false
  def bool(nil), do: false
  def bool(_term), do: true

  @doc """
  Filters out `nil` values or any key value pairs where the value is `nil`.

  This is inspired by Ruby.

  ## Examples

        iex> compact(%{a: 1, b: nil, c: nil, d: 4})
        %{a: 1, d: 4}

        iex> compact(a: 1, b: nil, c: nil, d: 4)
        [a: 1, d: 4]

        iex> compact([1, 2, 3, nil, a: 1, b: nil])
        [1, 2, 3, a: 1]
  """
  @spec compact(Enumerable.t()) :: Enumerable.t()
  def compact(%{} = map) do
    map
    |> do_compact()
    |> Map.new()
  end

  def compact(enumerable), do: do_compact(enumerable)

  defp do_compact(enumerable) do
    Enum.filter(enumerable, fn
      nil -> false
      {_, nil} -> false
      _ -> true
    end)
  end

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
