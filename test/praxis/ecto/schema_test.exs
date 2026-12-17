defmodule Praxis.Ecto.SchemaTest do
  use ExUnit.Case, async: true

  alias Praxis.Annotation.Registry

  defmodule EmbeddedSchema do
    use Praxis.Ecto.Schema

    embedded_schema do
      field :name, :string,
        description:
          "The person's full name, including given, family, and middle names, as well as suffixes.",
        hint: "Must include at least a given and family name.",
        label: "full name",
        source: :full_name

      field :date_of_birth, :date,
        description: [
          admin: "The person's date of birth. Used to send birthday announcements.",
          default: "The person's date of birth."
        ]
    end
  end

  defmodule EmbeddedSchemaCustomAnnotations do
    use Praxis.Ecto.Schema

    embedded_schema [:about, loud: {Praxis.Test.Support.Schema, :to_loud}] do
      field :custom_1, :string, about: "Custom field."
      field :custom_2, :string, loud: "CUSTOM TWO"
    end
  end

  defmodule Schema do
    use Praxis.Ecto.Schema

    schema "person" do
      field :date_of_birth, :date,
        description: [
          admin: "The person's date of birth. Used to send birthday announcements.",
          default: "The person's date of birth."
        ]

      field :meta, :map, default: %{}, virtual: true

      field :name, :string,
        description:
          "The person's full name, including given, family, and middle names, as well as suffixes.",
        label: "full name",
        source: :full_name
    end
  end

  defmodule SchemaCustomAnnotations do
    use Praxis.Ecto.Schema

    schema "custom", [:about, loud: {Praxis.Test.Support.Schema, :to_loud}] do
      field :custom_1, :string, about: "Custom field."
      field :custom_2, :string, loud: "CUSTOM TWO"
    end
  end

  @embedded_schemas [EmbeddedSchema, EmbeddedSchemaCustomAnnotations]
  @schemas [Schema, SchemaCustomAnnotations]

  describe "embedded_schema/2" do
    test "adds annotation registries to embedded schemas" do
      for embedded_schema <- @embedded_schemas do
        assert %Registry{} = embedded_schema.__praxis__(:annotations)

        # Ensure catchall works.
        refute embedded_schema.__praxis__(:not_an_extension)
      end
    end

    test "adds default descriptions to fields" do
      assert text(EmbeddedSchema, :name, :description) ==
               "The person's full name, including given, family, and middle names, as well as suffixes."

      assert text(EmbeddedSchema, :name, :hint) ==
               "Must include at least a given and family name."
    end

    test "adds scoped descriptions to fields" do
      assert text(EmbeddedSchema, :date_of_birth, :description, :admin) ==
               "The person's date of birth. Used to send birthday announcements."
    end

    test "creates default labels for fields" do
      assert text(EmbeddedSchema, :date_of_birth, :label) == "date of birth"
    end

    test "overrides default labels for fields when explicitly provided" do
      assert text(EmbeddedSchema, :name, :label) == "full name"
    end

    test "uses custom annotation types when provided" do
      assert text(EmbeddedSchemaCustomAnnotations, :custom_1, :about) == "Custom field."
    end

    test "uses custom default values when provided" do
      assert text(EmbeddedSchemaCustomAnnotations, :custom_1, :loud) == "CUSTOM 1"
    end

    test "overrides custom default values for fields when explicitly provided" do
      assert text(EmbeddedSchemaCustomAnnotations, :custom_2, :loud) == "CUSTOM TWO"
    end

    test "properly uses macros from `Ecto.Schema`" do
      # Sanity check to ensure `Ecto.Schema.embedded_schema/1` continues working
      # as expected.

      refute EmbeddedSchema.__schema__(:source)
      assert EmbeddedSchema.__schema__(:field_source, :name) == :full_name
      assert EmbeddedSchema.__schema__(:fields) == [:id, :name, :date_of_birth]
      assert EmbeddedSchema.__schema__(:type, :name) == :string
    end
  end

  describe "schema/3" do
    test "adds annotation registries to schema" do
      for schema <- @schemas do
        assert %Registry{} = schema.__praxis__(:annotations)

        # Ensure catchall works.
        refute schema.__praxis__(:not_an_extension)
      end
    end

    test "adds default descriptions to fields" do
      assert text(Schema, :date_of_birth, :description) == "The person's date of birth."

      assert text(Schema, :name, :description) ==
               "The person's full name, including given, family, and middle names, as well as suffixes."
    end

    test "adds scoped descriptions to fields" do
      assert text(Schema, :date_of_birth, :description, :admin) ==
               "The person's date of birth. Used to send birthday announcements."
    end

    test "creates default labels for fields" do
      assert text(Schema, :date_of_birth, :label) == "date of birth"
    end

    test "overrides default labels for fields when explicitly provided" do
      assert text(Schema, :name, :label) == "full name"
    end

    test "uses custom annotation types when provided" do
      assert text(SchemaCustomAnnotations, :custom_1, :about) == "Custom field."
    end

    test "uses custom default values when provided" do
      assert text(SchemaCustomAnnotations, :custom_1, :loud) == "CUSTOM 1"
    end

    test "overrides custom default values for fields when explicitly provided" do
      assert text(SchemaCustomAnnotations, :custom_2, :loud) == "CUSTOM TWO"
    end

    test "properly uses macros from `Ecto.Schema`" do
      # Sanity check to ensure `Ecto.Schema.schema/2` continues working as
      # expected.
      assert Schema.__schema__(:field_source, :name) == :full_name
      assert Schema.__schema__(:fields) == [:id, :date_of_birth, :name]
      assert Schema.__schema__(:source) == "person"
      assert Schema.__schema__(:type, :name) == :string
      assert Schema.__schema__(:virtual_fields) == [:meta]
    end
  end

  defp text(schema, field, type, scope \\ nil) do
    :annotations
    |> schema.__praxis__()
    |> Registry.text({field, type}, scope)
  end
end
