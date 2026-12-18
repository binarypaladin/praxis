defmodule Praxis.Ecto.Changeset do
  @moduledoc """
  Conveniences and extra validations that work with `Ecto.Changeset`. Just `use
  Praxis.Ecto.Changeset` and this will be imported along with `Ecto.Changeset`.
  """

  import Ecto.Changeset

  @doc """
  This is a convenience for using ["schemaless"
  changesets](https://ecto.hexdocs.pm/Ecto.Changeset.html#module-schemaless-changesets).

  We use the name "virtual" instead because, admittedly, "schemaless" really
  annoys me. Sorry to buck convention, but... we're doing it. Moreover, one of
  the main purposes for this kind of changeset is avoiding `:virtual` fields on
  schemas. They're nice for one offs, but this tends to be a better pattern for
  forms and APIS and such.

  This also has a couple other convenience:

  * `permitted` may be set to `:all` which will include all fields in `types`.
  * `types` may be provided as a keyword list.
  * `types` may contain either atoms (types) or a tuple of atoms and options.

  ## Options

  * `:data` - The starting data. Defaults to `%{}`.

  Plus, all options supported by `Ecto.Changeset.cast/4`.

  ## Type Options

  * `:required` - This will cause `Ecto.changeset.validate_required/1` to run
    on the field. Defaults to `false`. If a string is passed, it will be used
    as the `:message` option.
  """
  @spec cast_virtual(
          %{atom() => atom() | {atom() | keyword()}} | keyword(atom()),
          map(),
          [atom()] | :all,
          keyword()
        ) ::
          Ecto.Changeset.t()
  def cast_virtual(types, params, permitted, opts \\ []) do
    {types_by_field, opts_by_field} = types_and_field_opts(types)
    {data, opts} = Keyword.pop(opts, :data, %{})

    {data, types_by_field}
    |> cast(params, permitted(permitted, types_by_field), opts)
    |> maybe_validate_required(opts_by_field)
  end

  defp types_and_field_opts(types) do
    Enum.reduce(types, {%{}, %{}}, fn
      {field, type_and_maybe_opts}, {types_by_field, opts_by_field} ->
        {type, field_opts} = type_with_opts(type_and_maybe_opts)
        {Map.put(types_by_field, field, type), Map.put(opts_by_field, field, field_opts)}
    end)
  end

  defp type_with_opts(type) when is_atom(type), do: {type, []}
  defp type_with_opts({type, opts}) when is_atom(type) and is_list(opts), do: {type, opts}

  defp permitted(:all, types), do: Map.keys(types)
  defp permitted(permitted, _types) when is_list(permitted), do: permitted

  def maybe_validate_required(changeset, opts_by_field) do
    Enum.reduce(opts_by_field, changeset, fn {field, opts}, changeset ->
      case Keyword.get(opts, :required) do
        falsy when falsy in [false, nil] -> changeset
        <<message::binary>> -> validate_required(changeset, [field], message: message)
        _truthy -> validate_required(changeset, [field])
      end
    end)
  end

  @doc """
  Every find yourself doing this:

      def maybe_validate_something(Ecto.Changeset%{valid?: true} = changeset) do
        ...
      end

      def maybe_validate_something(changeset), do: changeset

  Use this instead. `change_fn` is called only for a valid changeset.
  """
  @spec with_valid_changeset(Ecto.Changeset.t(), (Ecto.Changeset.t() -> Ecto.Changeset.t())) ::
          Ecto.Changeset.t()
  def with_valid_changeset(%Ecto.Changeset{valid?: true} = changeset, change_fn)
      when is_function(change_fn, 1) do
    change_fn.(changeset)
  end

  def with_valid_changeset(changeset, _change_fn) do
    changeset
  end

  @doc """
  Convenience to import both `Ecto.Changeset` and `Praxis.Ecto.Changeset`.
  """
  defmacro __using__(_opts) do
    quote do
      import Ecto.Changeset
      import unquote(__MODULE__)
    end
  end
end
