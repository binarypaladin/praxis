defmodule Praxis.Ecto.ChangesetTest do
  use ExUnit.Case, async: true
  use Praxis.Ecto.Changeset

  @types %{name: {:string, required: true}, age: :integer}
  @changeset cast_virtual(@types, %{name: "John", age: 21}, :all)

  describe "cast_virtual/4" do
    test "casts values in a schemaless changeset" do
      assert %Ecto.Changeset{changes: %{name: "Jane", age: 42}, data: data, valid?: true} =
               cast_virtual(@types, %{name: "Jane", age: 42}, :all)

      # Check default value for `:data`
      assert data == %{}
    end

    test "allows `:data` to be set in options" do
      assert %Ecto.Changeset{data: data, valid?: true} =
               cast_virtual(@types, %{name: "Joseph", age: 12}, :all, data: %{name: "Joe"})

      assert data == %{name: "Joe"}
    end

    test "permits only select keys in params" do
      assert %Ecto.Changeset{changes: %{name: "Alice"} = changes, valid?: true} =
               cast_virtual(@types, %{name: "Alice", age: 42}, [:name])

      refute Map.has_key?(changes, :age)
    end

    test "requires values specified in types" do
      assert %Ecto.Changeset{
               errors: [name: {"can't be blank", [validation: :required]}],
               valid?: false
             } =
               cast_virtual(@types, %{}, :all)
    end

    test "requires values specified in types with custom message" do
      assert %Ecto.Changeset{
               errors: [name: {"is necessary!", [validation: :required]}],
               valid?: false
             } =
               cast_virtual([name: {:string, required: "is necessary!"}], %{}, :all)
    end
  end

  describe "with_valid_changeset/2" do
    test "makes additional changes to valid changeset" do
      assert %Ecto.Changeset{valid?: true, changes: %{age: 25}} =
               with_valid_changeset(@changeset, &put_change(&1, :age, 25))
    end

    test "returns invalid changeset with no changes" do
      assert %Ecto.Changeset{valid?: false, changes: %{age: 21}} =
               @changeset
               |> add_error(:age, "too old")
               |> with_valid_changeset(&put_change(&1, :age, 25))
    end
  end
end
