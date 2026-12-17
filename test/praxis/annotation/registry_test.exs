defmodule Praxis.Annotation.RegistryTest do
  use ExUnit.Case, async: true

  alias Praxis.Annotation
  alias Praxis.Annotation.Registry

  @data [
    {{:action, :update}, description: [default: " update default ", admin: " update admin "]},
    name: [
      description: [default: "name default", admin: "name admin"],
      label: "name label"
    ],
    date_of_birth: %{
      description: %{default: "dob default", admin: "dob admin"},
      label: "dob label"
    }
  ]

  @registry Registry.new(@data)

  describe "by_key/3" do
    test "returns all annotations from a registry by key" do
      assert %{
               description: %Annotation{key: :name, type: :description},
               label: %Annotation{key: :name, type: :label}
             } = Registry.by_key(@registry, :field, :name)
    end
  end

  describe "by_type/3" do
    test "returns all annotations from a registry by type" do
      assert %{
               name: %Annotation{key: :name, type: :description},
               date_of_birth: %Annotation{key: :date_of_birth, type: :description}
             } = Registry.by_type(@registry, :description)
    end
  end

  describe "new/2" do
    test "creates a registry of annotations from a data structure" do
      %Registry{
        annotations: %{
          {:action, :update, :description} => %Annotation{
            key: :update,
            subject: :action,
            type: :description,
            format: :markdown,
            default: "update default",
            scopes: %{admin: "update admin"}
          },
          {:field, :date_of_birth, :description} => %Annotation{
            key: :date_of_birth,
            subject: :field,
            type: :description,
            format: :markdown,
            default: "dob default",
            scopes: %{admin: "dob admin"}
          },
          {:field, :date_of_birth, :label} => %Annotation{
            key: :date_of_birth,
            subject: :field,
            type: :label,
            format: :markdown,
            default: "dob label",
            scopes: %{}
          },
          {:field, :name, :description} => %Annotation{
            key: :name,
            subject: :field,
            type: :description,
            format: :markdown,
            default: "name default",
            scopes: %{admin: "name admin"}
          },
          {:field, :name, :label} => %Annotation{
            key: :name,
            subject: :field,
            type: :label,
            format: :markdown,
            default: "name label",
            scopes: %{}
          }
        },
        keys_by_subject: %{
          action: actions,
          field: fields
        },
        types: types
      } = Registry.new(@data)

      # Ensure a map works as well as a keyword list.
      assert Registry.new(@data) == @data |> Map.new() |> Registry.new()

      assert actions == MapSet.new([:update])
      assert fields == MapSet.new([:name, :date_of_birth])
      assert types == MapSet.new([:label, :description])
    end

    test "cascades opts to each annotation" do
      %Registry{
        annotations: %{
          {:action, :update, :description} => %Annotation{
            format: :html,
            default: " update default ",
            scopes: %{admin: " update admin "}
          }
        }
      } = Registry.new(@data, format: :html, trim?: false)
    end
  end

  describe "text/3" do
    test "gets default text from an annotation in the registry" do
      assert Registry.text(@registry, {:field, :name, :label}) == "name label"
    end

    test "gets default text and defaults the subject as `:field`" do
      assert Registry.text(@registry, {:name, :label}) == "name label"
    end

    test "gets default text and defaults the subject as `:field` and type as `:description`" do
      assert Registry.text(@registry, :name) == "name default"
    end

    test "gets scoped text for an annotation in the registry" do
      assert Registry.text(@registry, :date_of_birth, :admin) == "dob admin"
    end

    test "falls back to default text when provided scope does not exist" do
      assert Registry.text(@registry, :date_of_birth, :docs) == "dob default"
    end

    test "returns nil for non-existent annotation" do
      refute Registry.text(@registry, {:action, :update, :label})
      refute Registry.text(@registry, {:update, :label})
      refute Registry.text(@registry, :update)
    end
  end
end
