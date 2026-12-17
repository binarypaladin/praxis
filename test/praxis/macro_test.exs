defmodule Praxis.MacroTest do
  use ExUnit.Case, async: true

  defmodule TestModule do
    import Praxis.Macro

    defpraxis :extension_1 do
      %{name: :extension_1}
    end

    defpraxis :extension_2 do
      %{name: :extension_2}
    end
  end

  test "adds `__praxis__/1` function and includes catchall" do
    assert TestModule.__praxis__(:extension_1) == %{name: :extension_1}
    assert TestModule.__praxis__(:extension_2) == %{name: :extension_2}
    refute TestModule.__praxis__(:extension_3)
  end
end
