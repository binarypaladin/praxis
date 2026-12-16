defmodule Praxis.UtilTest do
  use ExUnit.Case, async: true

  doctest Praxis.Util, import: true

  describe "maybe_atomize/1" do
    test "raises an error when a string is not an existing atom" do
      assert_raise(ArgumentError, fn ->
        Praxis.Util.maybe_atomize("most certainly not an existing atom")
      end)
    end
  end
end
