defmodule Praxis.RandomString do
  @moduledoc """
  Random strings are all over. One time codes. Quick random identifiers.
  Whatever.

  Use built in collections or your own.

  `new/2` and `new/4` are probably what you're looking for most of the time.
  """

  @type collection() :: atom() | [atom()] | String.t() | [String.t()] | tuple()

  alpha_lower = Enum.map(?a..?z, &to_string([&1]))
  numeric = Enum.map(?0..?9, &to_string([&1]))
  hex_lower = numeric ++ Enum.take(alpha_lower, 6)

  @collections %{
    alpha_lower: alpha_lower,
    alpha_upper: Enum.map(alpha_lower, &String.upcase/1),
    numeric: numeric,
    hex_lower: hex_lower,
    hex_upper: Enum.map(hex_lower, &String.upcase/1)
  }

  @doc """
  Prebuilt collections for command random strings. They include:

  * `:alpha_lower`
  * `:alpha_upper`
  * `:numeric`
  * `:hex_lower`
  * `:hex_upper`
  """
  def collections, do: @collections

  @doc """
  Gets a collection by key. For a complete list, see `collection/0`.
  """
  @spec collection(atom() | [atom()]) :: term()
  def collection(key) when is_atom(key), do: Map.fetch!(collections(), key)

  @doc """
  `new_list/2` but returns a string.
  """
  @spec new(collection(), pos_integer()) :: String.t()
  def new(collection, size) do
    collection
    |> new_list(size)
    |> Enum.join("")
  end

  @doc """
  A very common pattern with random string lists is that they are divided by
  chunks of fixed sizes, like four characters and then a dash. This handles
  that. Give it a `chunk_size` and a `divider` and you've got a pretty standard
  random string.
  """
  def new(collection, size, chunk_size, divider \\ "-") do
    collection
    |> new_list(size)
    |> Enum.chunk_every(chunk_size)
    |> Enum.join(divider)
  end

  @doc """
  Creates a list of random strings of a given `size` where each string is an
  item in the `collection`. If string is provided as a collection, it will be
  split into a list of graphemes. Additionally, the list should be unique.

  The atom keys in `collection/0` can be passed in as either part of a list or
  alone. This means `new_list(:numeric, 8)` will give you a list with eight
  random numeric strings. You can combine these like so:
  `new_list([:alpha_upper, :numeric], 8)`. This behavior does not extend to
  tuples.

  Technically speaking, when providing a list or tuple, it can contain strings
  longer than a single character and while that will totally work, the results
  probably aren't what you want.
  """
  @spec new_list(collection(), pos_integer()) :: [String.t()]
  def new_list(collection_key, size) when is_atom(collection_key) do
    collection_key
    |> collection()
    |> new_list(size)
  end

  def new_list(<<string::binary>>, size) do
    string
    |> String.graphemes()
    |> new_list(size)
  end

  def new_list(list, size) when is_list(list) do
    list
    |> Enum.flat_map(fn
      <<string::binary>> -> [string]
      key when is_atom(key) -> collection(key)
    end)
    |> List.to_tuple()
    |> new_list(size)
  end

  def new_list(tuple, size) when is_tuple(tuple) do
    range = tuple_size(tuple)
    Enum.map(0..(size - 1), fn _ -> random_elem(tuple, range) end)
  end

  defp random_elem(tuple, range) do
    elem(tuple, :crypto.strong_rand_range(range))
  end
end
