defmodule Praxis.AnnotationTest do
  use ExUnit.Case, async: true

  alias Praxis.Annotation
  alias Praxis.Annotation.InvalidFormatError
  alias Praxis.Annotation.InvalidTypeError

  describe "new/5" do
    test "creates a new annotation without :scopes" do
      assert %Annotation{
               default: "default text",
               format: :markdown,
               key: :name,
               subject: :field,
               scopes: scopes,
               type: :description
             } = Annotation.new(:name, :description, "default text")

      assert scopes == %{}
    end

    test "creates a new annotation with :scopes" do
      assert %Annotation{default: "default text", scopes: scopes} =
               Annotation.new(:name, :description, "default text", %{admin: "admin text"})

      assert scopes == %{admin: "admin text"}
    end

    test "raises error with invalid :scope" do
      assert_raise(InvalidTypeError, fn ->
        Annotation.new(:name, :description, "default text", %{default: "other default text"})
      end)
    end

    test "raises error with invalid :subject" do
      assert_raise(InvalidTypeError, fn ->
        Annotation.new({nil, :name}, :description, "default text")
      end)
    end

    test "raises error with invalid :type" do
      assert_raise(InvalidTypeError, fn -> Annotation.new(:name, true, "default text") end)
    end

    test "uses a user defined :format" do
      assert %Annotation{format: :html} =
               Annotation.new(:name, :description, "default text", format: :html)
    end

    test "raises error with invalid :format" do
      assert_raise(InvalidFormatError, fn ->
        Annotation.new(:name, :description, "default text", format: :docx)
      end)
    end

    test "trims annotation text" do
      assert %Annotation{default: "default text", scopes: %{admin: "admin text"}} =
               Annotation.new(:name, :description, " default text ", %{admin: " admin text "})
    end

    test "does not trim annotation text with trim?: false" do
      assert %Annotation{default: " default text ", scopes: %{admin: " admin text "}} =
               Annotation.new(:name, :description, " default text ", %{admin: " admin text "},
                 trim?: false
               )
    end

    test "defaults the subject to :field if none is provided" do
      assert %Annotation{subject: :field} = Annotation.new(:name, :description, "default text")
    end

    test "uses a custom subject when provided provided" do
      assert %Annotation{
               default: "default text",
               key: :name,
               subject: :action,
               type: :label
             } = Annotation.new({:action, :name}, :label, "default text")
    end
  end

  describe "sanitize/2" do
    test "trims whitespace from string" do
      assert Annotation.sanitize(" Description.\n\n") == "Description."
    end

    test "does not trim whitespace from string with trim?: false" do
      assert Annotation.sanitize(" Description.\n\n", trim?: false) == " Description.\n\n"
    end

    test "converts nil to an empty string" do
      assert Annotation.sanitize(nil) == ""
    end
  end

  @annotation Annotation.new(:name, :description, "default text", %{admin: "admin text"})

  describe "text/1" do
    test "gets default text for annotation" do
      assert Annotation.text(@annotation) == "default text"
    end
  end

  describe "text/2" do
    test "gets default text for annotation" do
      assert Annotation.text(@annotation, nil) == "default text"
      assert Annotation.text(@annotation, :default) == "default text"
    end

    test "gets scoped text for annotation" do
      assert Annotation.text(@annotation, :admin) == "admin text"
    end

    test "falls back to default text when provided scope does not exist" do
      assert Annotation.text(@annotation, :docs) == "default text"
    end
  end

  describe "to_default_label/1" do
    test "converts field name to a default label" do
      assert Annotation.to_default_label(:full_name) == "full name"
    end
  end
end
