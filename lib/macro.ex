defmodule Praxis.Macro do
  @moduledoc """
  A lot of `Praxis` is designed around adding functionality to modules on an à
  la carte basis. This is handled by adding a `__praxis__/1` function that takes
  a single atom and returns data structures that provide context for extended
  functionality. `nil` means the feature is unsupported.
  """

  @doc """
  Creates a `__praxis__/1` function for a given `:key` and adds a
  `@before_compile` hook to add a catch all function to return `nil`. (See
  `Praxis.Macro.Catchall`).

  _Always_ use this macro for adding `Praxis` extensions to modules.
  """
  defmacro defpraxis(key, do: block) when is_atom(key) do
    quote do
      def __praxis__(unquote(key)), do: unquote(block)
      @before_compile unquote(__MODULE__).Catchall
    end
  end
end
