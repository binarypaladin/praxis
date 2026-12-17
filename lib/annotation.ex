defmodule Praxis.Annotation do
  @moduledoc """
  Annotations are structures meant to provide contextual information about
  some aspect of another module that can be used in a programmatic way.

  Unlike documentation, annotations are meant to be used where they can serve
  multiple duties as both code documentation _and_ in a machine friendly way as
  either part of UIs or in public documentation or specification (i.e. an
  OpenAPI Spec).

  ## Types

  The `:type` refers to the kind of annotation. The two most common examples
  would be a general `:description` and a field `:label`. These are entirely
  arbitrary.

  ## Formats

  By default, annotations are presumed to be in markdown. `formats/0` provides a
  complete list of supported formats.

  ## Scopes

  Annotations may be scoped in a keyword list allowing for different annotations
  based on a context. For example, your public documentation might require a
  different description that what would appear in an administrative UI. Scopes
  are entirely arbitrary so use as many as you want.

  The `:default` value will always be used when a non-existent scope is called
  so it is only necessary to override scopes that have unique text.
  """

  import Praxis.Util

  alias Praxis.Annotation.Registry

  @annotation_formats [:html, :markdown, :plain]
  @default_format :markdown
  @invalid_types [nil, false, true, :default]

  defstruct [:key, :subject, :type, :format, :default, scopes: %{}]

  @type annotation_format :: :html | :markdown | :plain
  @type scopes :: %{atom() => String.t()}
  @type key_and_maybe_subject :: {atom(), atom() | String.t()} | atom() | String.t()

  @type t() :: %__MODULE__{
          default: String.t() | nil,
          format: annotation_format(),
          key: atom(),
          scopes: scopes(),
          subject: atom(),
          type: atom()
        }

  @doc """
  To provide annotations, a module only needs to implement this callback and
  return an appropriate `Praxis.Annotation.Registry`. `defannotations/2` the
  most convenient way to do this.
  """
  @callback __praxis__(:annotations) :: Registry.t()

  defmodule InvalidFormatError do
    defexception [:message]

    @impl Exception
    def exception(format) do
      %__MODULE__{
        message:
          "unsupported format #{inspect(format)}, expected one of: #{inspect(Praxis.Annotation.formats())}"
      }
    end
  end

  defmodule InvalidTypeError do
    defexception [:message]

    @impl Exception
    def exception(type) do
      %__MODULE__{
        message:
          "invalid type #{inspect(type)}, can be any atom except: #{inspect(Praxis.Annotation.invalid_types())}"
      }
    end
  end

  @doc """
  Creates a new `Praxis.Annotation.Registry` from `data_or_registry` (see
  `Praxis.Annotation.Registry.new/2`) and defines the related annotations
  callback.
  """
  defmacro defannotations(data_or_registry, opts \\ []) do
    registry = Registry.new(data_or_registry, opts)

    quote do
      require Praxis.Macro

      Praxis.Macro.defpraxis :annotations do
        unquote(Macro.escape(registry))
      end
    end
  end

  @doc """
  Valid annotation text formats.
  """
  @spec formats :: [atom()]
  def formats, do: @annotation_formats

  @doc """
  Keys that may not be used as types.
  """
  @spec invalid_types :: [atom()]
  def invalid_types, do: @invalid_types

  @doc """
  See `new/5`.
  """
  @spec new(atom(), atom(), String.t()) :: t()
  def new(field, type, default), do: new(field, type, default, %{})

  @doc """
  See `new/5`.
  """
  @spec new(atom(), atom(), String.t(), scopes()) :: t()
  def new(field, type, default, %{} = scopes) do
    new(field, type, default, scopes, [])
  end

  @spec new(atom(), atom(), String.t(), keyword()) :: t()
  def new(field, type, default, opts) when is_list(opts) do
    new(field, type, default, %{}, opts)
  end

  @doc """
  Creates a new annotation. Converts certain fields to atoms from strings and
  validates the `:subject`, `:type`, `:format`, and `:scope`. Text for
  `:default` and as part of a scope is, by default, trimmed.

  ## Options

  * `:format` - The `:format` to be used. Defaults to `:markdown`.
  * `:trim?` - Trims whitespace from annotation text. Defaults to `true`.

  """
  @spec new(key_and_maybe_subject(), atom(), String.t(), scopes(), keyword()) :: t()
  def new({subject, key}, type, default, %{} = scopes, opts) do
    %__MODULE__{
      key: maybe_atomize(key),
      subject: validate_type!(subject),
      type: validate_type!(type),
      format:
        opts
        |> Keyword.get(:format, @default_format)
        |> maybe_atomize()
        |> validate_format!(),
      default: sanitize(default, opts),
      scopes:
        Map.new(scopes, fn {scope, text} ->
          {scope |> maybe_atomize() |> validate_type!(), sanitize(text, opts)}
        end)
    }
  end

  def new(key, type, default, scopes, opts) do
    new({:field, key}, type, default, scopes, opts)
  end

  defp validate_format!(format) when format in @annotation_formats, do: format

  defp validate_format!(format) do
    raise InvalidFormatError, format
  end

  defp validate_type!(type) when not is_atom(type) or type in @invalid_types do
    raise InvalidTypeError, type
  end

  defp validate_type!(type) when is_atom(type), do: type

  @doc """
  Sanitizes annotation text. Converts `nil` values to empty strings and, by
  default, trims whitespace.

  ## Options

  * `:trim?` - Trims whitespace from annotation text. Defaults to `true`.
  """
  @spec sanitize(String.t() | nil, keyword()) :: String.t()
  def sanitize(text, opts \\ [])

  def sanitize(<<text::binary>>, opts) do
    if Keyword.get(opts, :trim?, true),
      do: String.trim(text),
      else: text
  end

  def sanitize(nil, opts), do: sanitize("", opts)

  @doc """
  As `text/2` using the `:default` annotation.
  """
  @spec text(t()) :: String.t() | nil
  def text(%__MODULE__{default: default}), do: default

  @doc """
  Gets text for a scope. If `nil` or `:default` is passed as a scope, it will
  return the default value. For any other key it will look up the scope and, if
  present, return that text. Otherwise the default will be returned.
  """
  @spec text(t(), atom()) :: String.t() | nil
  def text(annotation, scope) when scope in [nil, :default] do
    text(annotation)
  end

  def text(%__MODULE__{scopes: scopes} = annotation, scope) do
    Map.get_lazy(scopes, scope, fn -> text(annotation) end)
  end

  @doc """
  While labels aren't "special" per se, they're so common, especially when
  working with field-based annotations, that having defaults is nice. This
  converts the field name to a string and then removed underscores.
  """
  @spec to_default_label(term()) :: String.t()
  def to_default_label(field) do
    field
    |> to_string()
    |> String.replace("_", " ")
  end
end
