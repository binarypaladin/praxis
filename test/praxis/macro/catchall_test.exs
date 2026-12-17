defmodule Praxis.Macro.CatchallTest do
  use ExUnit.Case, async: true

  defmodule TestModuleDef do
    @before_compile Praxis.Macro.Catchall

    def __praxis__(:extension_1), do: %{name: :extension_1}
  end

  defmodule TestModuleNoDef do
    @before_compile Praxis.Macro.Catchall
  end

  test "adds `__praxis__/1` catchall" do
    assert TestModuleDef.__praxis__(:extension_1) == %{name: :extension_1}
    refute TestModuleDef.__praxis__(:extension_2)
  end

  test "does not add `__praxis__/1` if other function clause not defined" do
    refute function_exported?(TestModuleNoDef, :__praxis__, 1)
  end
end
