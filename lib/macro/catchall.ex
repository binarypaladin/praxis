defmodule Praxis.Macro.Catchall do
  @moduledoc """
  A module for adding a catchall `__praxis__/1` function to a given module.
  See `Praxis.Macro.defpraxis/2` for details on usage.
  """

  @doc """
  Whether or nor to define anything in the callback. The `module` is expected to
  be passed to this function at compile time.
  """
  @spec define?(module()) :: boolean()
  def define?(module) do
    !Module.get_attribute(module, :praxis_catchall_defined?) &&
      Module.defines?(module, {:__praxis__, 1})
  end

  @doc """
  Adds a catchall `__praxis__/1` function to a given module.
  """
  defmacro __before_compile__(_env) do
    quote do
      if unquote(__MODULE__).define?(__MODULE__) do
        def __praxis__(atom) when is_atom(atom), do: nil
        Module.put_attribute(__MODULE__, :praxis_catchall_defined?, true)
      end
    end
  end
end
