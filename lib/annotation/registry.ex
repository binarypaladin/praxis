defmodule Praxis.Annotation.Registry do
  @moduledoc """
  Annotation registries store collections of annotations typically for a module
  but there's no reason it couldn't be used for other purposes.

  The `:annotations` map stores all annotations keyed by a tuple of the subject,
  key, and type. So, for a field's label it would be something like `{:field,
  :name, :label}`. This combination of values will be unique. `:field` is so
  common that if type item tuples are passed in, `:field` is the presumed
  subject.

  `new/2` can be used to create a registry and annotations all at once from
  semi-arbitrary data.

  `text/3` is the recommended way to get text from a given annotation in the
  registry.
  """

  alias Praxis.Annotation

  defstruct annotations: %{}, keys_by_subject: %{}, types: []

  @type annotation_data ::
          {type :: atom(),
           String.t()
           | {String.t(), keyword(String.t())}
           | keyword(String.t())
           | %{atom() => String.t()}}

  @typedoc """
  Annotation data is a key value structure where the key represents an
  annotation's `:key` and the value is either the default text or a combination
  of text and scopes. This data will usually be fed from an options list and is
  designed with that in mind.
  """
  @type registry_data :: Enumerable.t({Annotation.key_and_maybe_subject(), annotation_data()})

  @type path :: atom() | {atom(), atom()} | {atom(), atom(), atom()}

  @type t() :: %__MODULE__{
          annotations: %{atom() => %{atom() => %{atom() => Annotation.t()}}},
          keys_by_subject: %{atom() => MapSet.t()},
          types: MapSet.t()
        }

  @doc """
  Gets all annotations for a given `key` and returns a map keyed by the `:type`.
  This is useful when working with a single subject and wanting to fetch all
  related annotations.

  `subject` is presumed to be `:field` if omitted.
  """
  @spec by_key(t(), atom(), atom()) :: %{atom() => Annotation.t()}
  def by_key(%{annotations: annotations}, subject \\ :field, key) do
    annotations
    |> Map.values()
    |> Enum.filter(&(&1.key == key && &1.subject == subject))
    |> Map.new(fn annotation -> {annotation.type, annotation} end)
  end

  @doc """
  Gets all annotations for a given `type` and returns a map keyed by the `:key`.

  `subject` is presumed to be `:field` if omitted.
  """
  @spec by_type(t(), atom(), atom()) :: %{atom() => Annotation.t()}
  def by_type(%{annotations: annotations}, subject \\ :field, type) do
    annotations
    |> Map.values()
    |> Enum.filter(&(&1.subject == subject && &1.type == type))
    |> Map.new(fn annotation -> {annotation.key, annotation} end)
  end

  @doc """
  Create a new `Praxis.Annotation.Registry` with annotations generated from
  `data`.

  See the `registry_data` type for formatting.

  ## Options

  See `Praxis.Annotations.new/5`. These are applied to all annotations created
  with the registry.
  """
  @spec new(annotation_data(), keyword()) :: t()
  def new(data, opts \\ []) do
    annotations = group_by_subject_and_type(data, opts)

    %__MODULE__{
      annotations: annotations,
      keys_by_subject: keys_by_subject(annotations),
      types: annotation_types(annotations)
    }
  end

  defp group_by_subject_and_type(data, opts) do
    data
    |> Enum.flat_map(fn {key_and_maybe_subject, annotations} ->
      Enum.map(annotations, fn
        {type, <<default::binary>>} ->
          Annotation.new(key_and_maybe_subject, type, default, opts)

        {type, {<<default::binary>>, scopes}} ->
          Annotation.new(key_and_maybe_subject, type, default, Map.new(scopes), opts)

        {type, scopes} when is_map(scopes) or is_list(scopes) ->
          {default, scopes} = find_default_annotation(scopes)
          Annotation.new(key_and_maybe_subject, type, default, scopes, opts)

        _ ->
          []
      end)
    end)
    |> Map.new(fn %{key: key, subject: subject, type: type} = annotation ->
      {{subject, key, type}, annotation}
    end)
  end

  defp find_default_annotation(scopes) do
    scopes = Map.new(scopes)
    {Map.get(scopes, :default) || Map.get(scopes, nil), Map.drop(scopes, [nil, :default])}
  end

  defp keys_by_subject(annotations) do
    annotations
    |> Enum.group_by(fn {k, _v} -> elem(k, 0) end, fn {k, _v} -> elem(k, 1) end)
    |> Map.new(fn {k, v} -> {k, MapSet.new(v)} end)
  end

  defp annotation_types(annotations) do
    annotations
    |> MapSet.new(fn {k, _v} -> elem(k, 2) end)
  end

  @doc """
  Gets text for an annotation in the registry. It's more or less the same as
  `Praxis.Annotation.text/2` but takes the key for a registry. If there are no
  matching entries, `nil` is returned.
  """
  @spec text(t(), path()) :: String.t()
  def text(registry, path, scope \\ nil)

  def text(registry, {_subject, _key, _type} = path, scope) do
    case Map.get(registry.annotations, path) do
      %Annotation{} = annotation -> Annotation.text(annotation, scope)
      _ -> nil
    end
  end

  def text(registry, {key, type}, scope) do
    text(registry, {:field, key, type}, scope)
  end

  def text(registry, key, scope) when is_atom(key) do
    text(registry, {:field, key, :description}, scope)
  end
end
