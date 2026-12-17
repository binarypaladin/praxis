defmodule Praxis.Test.Support.Schema do
  @moduledoc """
  Extra functions for testing schemas.
  """

  def to_loud(field) do
    field
    |> Praxis.Annotation.to_default_label()
    |> String.upcase()
  end
end
