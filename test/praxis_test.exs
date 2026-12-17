defmodule PraxisTest do
  use ExUnit.Case, async: true

  alias Praxis.ExtensionNotSupportedError

  defmodule ModuleWithExtension do
    import Praxis.Macro

    defpraxis :extension_1 do
      %{name: :extension_1}
    end
  end

  defmodule ModuleWithoutExtension do
  end

  describe "fetch/2" do
    test "returns {:ok, extension} if present" do
      assert Praxis.fetch(ModuleWithExtension, :extension_1) == {:ok, %{name: :extension_1}}
    end

    test "returns :error if extension is not present" do
      assert Praxis.fetch(ModuleWithExtension, :extension_2) == :error
      assert Praxis.fetch(ModuleWithoutExtension, :extension_1) == :error
    end
  end

  describe "fetch!/2" do
    test "returns {:ok, extension} if present" do
      assert Praxis.fetch!(ModuleWithExtension, :extension_1) == %{name: :extension_1}
    end

    test "raises error if extension is not present" do
      assert_raise ExtensionNotSupportedError,
                   "extension :extension_2 not supported in PraxisTest.ModuleWithExtension",
                   fn -> Praxis.fetch!(ModuleWithExtension, :extension_2) end

      assert_raise ExtensionNotSupportedError,
                   "extension :extension_2 not supported in PraxisTest.ModuleWithoutExtension",
                   fn -> Praxis.fetch!(ModuleWithoutExtension, :extension_2) end
    end
  end

  describe "get/2" do
    test "returns an extension if present" do
      assert Praxis.get(ModuleWithExtension, :extension_1) == %{name: :extension_1}
    end

    test "returns nil if extension is not present" do
      refute Praxis.get(ModuleWithExtension, :extension_2)
      refute Praxis.get(ModuleWithoutExtension, :extension_1)
    end
  end
end
