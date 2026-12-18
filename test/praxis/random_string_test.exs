defmodule Praxis.RandomStringTest do
  use ExUnit.Case, async: true

  alias Praxis.RandomString

  describe "collection/1" do
    test "returns a collection" do
      assert ["0", "1", "2" | _rest] = RandomString.collection(:numeric)
    end

    test "raises an exception for an invalid collection" do
      assert_raise KeyError, fn -> RandomString.collection(:pig_latin) end
    end
  end

  describe "new/2" do
    test "generates a random string with characters from a given string" do
      assert RandomString.new("ABCXYZ", 500) =~ ~r/[ABCXYZ]{500}/
    end

    test "generates a random string with characters in a given collection" do
      assert RandomString.new(:alpha_upper, 500) =~ ~r/[ABCDEFGHIJKLMNOPQRSTUVWXYZ]{500}/
    end

    test "generates a random string with characters in a mic of collections and strings" do
      assert RandomString.new([:numeric, "-", "_", :alpha_lower], 500) =~
               ~r/[-_0123456789abcdefghijklmnopqrstuvwxyz]{500}/
    end
  end

  describe "new/4" do
    test "generates a random string chunked by a divider" do
      assert RandomString.new(:alpha_lower, 16, 4, " ") =~
               ~r/[a-z]{4} [a-z]{4} [a-z]{4} [a-z]{4}/
    end
  end
end
