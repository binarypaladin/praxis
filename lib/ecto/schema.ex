defmodule Praxis.Ecto.Schema do
  @moduledoc """
  A drop-in replacement for `Ecto.Schema`. Allows extra options to be passed to
  `Ecto.Schema.field/2` that can be used with `Praxis` extensions.

  ## Additional Options

  * `:description` - Annotation option for type `:description`
  * `:hint` - Annotation option for type `:hint`
  * `:label` - Annotation option for type `:label`

  ### Overriding Annotation Options

  The default annotation types (see `default_annotation_types/0`) might not be
  enough for everyone. For instance, if you had a webapp that included helper or
  hint text, it might make sense to include here rather than in a UI depending
  on how the application is structured, especially if that text would be useful
  in API specifications or documentation.

  `schema/3` and `embedded_schema/2` support an extra argument to override the
  default types. Annotation types may be defined is just an atom (e.g.
  `:description`) or an atom with a module and function (e.g. `label:
  {Praxis.Annotation, :to_default_label}`). In the event a default is included,
  the field name will be passed to the function.

  ## Examples

  Below is an example of adding annotations to a schema with the `:description`
  and `:label` options. `:date_of_birth` includes scopes to provide different
  text based on arbitrary contexts.

      use Praxis.Ecto.Schema

      schema "person" do
        field :date_of_birth, :date,
          description: [
            admin: "The person's date of birth. Used to send birthday announcements.",
            default: "The person's date of birth."
          ]

        field :name, :string,
          description: "The person's full name, including given, family, and middle names, as well as suffixes.",
          label: "full name"
      end
  """

  defmodule MissingDefaultScopeError do
    defexception [:message]

    @impl Exception
    def exception(scopes) do
      %__MODULE__{
        message: "scoped annotations must contain a :default key, instead got: #{inspect(scopes)}"
      }
    end
  end

  @ecto_schema_macro_overrides [embedded_schema: 1, embedded_schema: 2, schema: 2, schema: 3]

  @doc """
  The default annotation types used by `schema/2` and `embedded_schema/1`.
  """
  @spec default_annotation_types :: [atom() | {atom(), {module(), atom()}}]
  def default_annotation_types do
    [:description, :hint, label: {Praxis.Annotation, :to_default_label}]
  end

  @doc """
  Same as `Ecto.Schema.embedded_schema/1` but adds more available options. See
  module documentation.

  The optional `annotation_types` argument can be used to customize the types of
  annotations supported.
  """
  defmacro embedded_schema(annotation_types \\ default_annotation_types(), do: block) do
    {block_without_annotations, defannotations} =
      extract_and_def_annotations(annotation_types, block)

    quote do
      unquote(defannotations)
      Ecto.Schema.embedded_schema(do: unquote(block_without_annotations))
    end
  end

  @doc """
  Same as `Ecto.Schema.schema/2` but adds more available options. See module
  documentation.

  The optional `annotation_types` argument can be used to customize the types of
  annotations supported.
  """
  defmacro schema(source, annotation_types \\ default_annotation_types(), do: block) do
    {block_without_annotations, defannotations} =
      extract_and_def_annotations(annotation_types, block)

    quote do
      unquote(defannotations)
      Ecto.Schema.schema(unquote(source), do: unquote(block_without_annotations))
    end
  end

  defp extract_and_def_annotations(types, block) do
    {types, _binding} = Code.eval_quoted(types, [], __ENV__)
    annotations = schema_annotations()
    block_without_annotations = Macro.postwalk(block, &put_annotations(&1, types, annotations))
    schema_annotations = Agent.get(annotations, & &1)
    Agent.stop(annotations)

    defannotations =
      quote do
        Praxis.Annotation.defannotations(unquote(schema_annotations))
      end

    {block_without_annotations, defannotations}
  end

  defp schema_annotations do
    {:ok, annotations} = Agent.start_link(fn -> [] end)
    annotations
  end

  defp put_annotations({:field, meta, [field, type, [_ | _] = opts]}, types, annotations) do
    {:field, meta, [field, type, extract_annotations(opts, types, field, annotations)]}
  end

  defp put_annotations(ast, _types, _annotations), do: ast

  defp extract_annotations(opts, types, field, annotations) do
    types
    |> Enum.map(fn
      {key, {_, _} = _default} when is_atom(key) -> key
      key when is_atom(key) -> key
    end)
    |> Enum.reduce(opts, fn annotation_type, opts ->
      opts
      |> Keyword.pop(annotation_type)
      |> then(fn {annotation_val, opts} ->
        put_annotation(annotations, field, annotation_type, annotation_val, types)
        opts
      end)
    end)
  end

  defp put_annotation(annotations, field, annotation_type, annotation_val, types) do
    Agent.update(annotations, fn annotations ->
      annotations
      |> Keyword.get(field, [])
      |> maybe_put_default(field, annotation_type, annotation_val, types)
      |> then(&Keyword.put(annotations, field, &1))
    end)
  end

  defp maybe_put_default(annotations, field, annotation_type, annotation_val, types) do
    case annotation_val || annotation_default(types, annotation_type, field) do
      [{scope, <<_text::binary>>} | _] = scoped_annotations when is_atom(scope) ->
        Keyword.put(annotations, annotation_type, ensure_default_scope!(scoped_annotations))

      <<text::binary>> ->
        Keyword.put(annotations, annotation_type, text)

      _ ->
        annotations
    end
  end

  defp annotation_default(types, type, field) do
    case Keyword.get(types, type) do
      {module, default_fn} -> apply(module, default_fn, [field])
      _ -> nil
    end
  end

  defp ensure_default_scope!(scoped_annotations) do
    if !Enum.any?(scoped_annotations, fn {k, _v} -> k in [:default, nil] end) do
      raise MissingDefaultScopeError, scoped_annotations
    end

    scoped_annotations
  end

  @doc """
  Use in place of `use Ecto.Schema` to include annotations and other extended
  options for each `field`.

  This is a bit of a hack that will modify the AST produced by `use Ecto.Schema`
  so that it doesn't import `schema/2` or `embedded_schema/1`, allowing macros
  of the same name to be used from this module, making this a drop in
  replacement for `use Ecto.Schema`.
  """
  defmacro __using__(_opts) do
    # praxis_annotations = Keyword.get(opts, :annotations, @default_annotations)

    # We need the macros from `Ecto.Schema` but don't want to import `schema/2`
    # or `embedded_schema/1`. This requires `Ecto.Schema` for the caller.
    caller =
      [Ecto.Schema | __CALLER__.requires]
      |> Enum.uniq()
      |> then(&Map.put(__CALLER__, :requires, &1))

    use_ecto_schema_without_import =
      [do: use(Ecto.Schema)]
      |> quote()
      |> Macro.expand(caller)
      # Expand `use Ecto.Schema` to the actual `__using__/1` macro.
      |> Macro.postwalk(fn
        # Expand `__using__/1` which will expose `import Ecto.Schema`.
        {{:., _, [Ecto.Schema, :__using__]}, _, _} = node ->
          Macro.expand(node, caller)

        node ->
          node
      end)
      |> Macro.postwalk(fn
        # Replace `import Ecto.Schema` with an import that excludes `schema/1`,
        # and `embedded_schema/2`.
        {:import, meta, [{:__aliases__, _, [:Ecto, :Schema]} = aliases, import_opts]} ->
          import_opts
          |> replace_ecto_imports()
          |> then(&{:import, meta, [aliases, &1]})

        node ->
          node
      end)

    quote do
      import unquote(__MODULE__), only: unquote(@ecto_schema_macro_overrides)

      require Praxis.Annotation

      unquote(use_ecto_schema_without_import)
    end
  end

  # This might be a little overkill considering the `import` injected by
  # `Ecto.Schema.__using__/1` hasn't changed in 11 years. However, if the import
  # options ever change, this should remain compatible.
  defp replace_ecto_imports(opts) do
    cond do
      only = Keyword.get(opts, :only) ->
        [only: Enum.reject(only, &(&1 in @ecto_schema_macro_overrides))]

      except = Keyword.get(opts, :except) ->
        [except: Enum.uniq(except ++ @ecto_schema_macro_overrides)]

      true ->
        [except: @ecto_schema_macro_overrides]
    end
  end
end
