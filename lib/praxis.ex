defmodule Praxis do
  @moduledoc """
  A hodgepodge toolkit of patterns, extensions, and conveniences that have been
  used in some real life projects.
  """

  @callback __praxis__(atom()) :: term()

  defmodule ExtensionNotSupportedError do
    defexception [:message]

    @impl Exception
    def exception({module, extension}) do
      %__MODULE__{
        message:
          "extension #{inspect(extension)} not supported in #{inspect(module, prefix: false)}"
      }
    end
  end

  @doc """
  As `get/2` but with an `:ok` tuple or `:error`.
  """
  @spec fetch(module(), atom()) :: {:ok, term()} | :error
  def fetch(module, extension) do
    case get(module, extension) do
      nil -> :error
      data -> {:ok, data}
    end
  end

  @doc """
  As `get/2` but raises `Praxis.ExtensionNotSupportedError` if the extension is
  not supported.
  """
  @spec fetch!(module(), atom()) :: term()
  def fetch!(module, extension) do
    case get(module, extension) do
      nil -> raise(ExtensionNotSupportedError, {module, extension})
      data -> data
    end
  end

  @doc """
  Returns `Praxis` extension data if the `module`:

    1. Supports this module's behaviour.
    2. Supports the `extension` (i.e. returns any value but `nil`).
  """
  @spec get(module(), atom()) :: term()
  def get(module, extension) do
    if function_exported?(module, :__praxis__, 1), do: module.__praxis__(extension)
  end
end
