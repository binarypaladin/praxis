defmodule Praxis.Result do
  @moduledoc """
  The ok/error pattern is pretty amazing. I imagine most of us in the Elixir
  world love it. Still, it can be a bit cumbersome to work with.

  On a foray across the internet in the days before it was entirely overrun by
  bots, I read this [fancy little
  article](https://katafrakt.me/2025/09/23/ocaml-flavoured-elixir/) and it
  reminded me that I had put together a utility module sorta like that and then
  promptly forgot about it. (Go me.)

  This is a refined version of that. It's a bunch of patterns that make it
  easier to pipeline the pattern without the use of `with`. (Don't get me wrong,
  I love `with` but I love pipelines more.)

  This is one of those style and ergonomics modules. Does that even matter as we
  approach 2027? I have opinions about if you if you think it doesn't, so there.
  I said it.

  Functions in this module should be named with importing in mind.
  """

  defmodule NotOkError do
    @moduledoc """
    An old colleague of mine hated seeing the name of this error in logs. Me too
    but his irritation offset my own about bugs.
    """

    defexception [:message, :not_ok_value]

    @impl true
    def exception(not_ok_value) do
      %__MODULE__{
        message: "Expected `{:ok, term}` and instead got: #{inspect(not_ok_value)}",
        not_ok_value: not_ok_value
      }
    end
  end

  @doc """
  Where `ok_or_error/1` and `ok_or_error/2` concern themselves with wrapping
  both ok and error paths, this is designed around providing detailed errors
  only on the error path. The use case is usually for a function returning true
  booleans or truthy/flasy (boolsy?) values. `:ok` is returned for truth values
  but an error (or error producing function) will give details on the error.

  This is designed with validators in mind meaning you could wrap multiple
  boolean checks together that provide details on the error. For example, if you
  had a function like `valid_contrived_format?/1` you could easily produce
  `{:error, "does not have a valid contrived format"}`.

  Two-element error tuples are passed as is. This can be helpful if some other
  function is returning an error. Otherwise, the value provided will be wrapped
  in an error.

  ## Examples

      iex> bool_to_tuple(true, :invalid)
      :ok

      iex> bool_to_tuple("truthy", :invalid)
      :ok

      iex> bool_to_tuple(false, :invalid)
      {:error, :invalid}

      iex> bool_to_tuple(nil, {:error, "Message."})
      {:error, "Message."}

      iex> bool_to_tuple(false, fn -> "Dynamic message." end)
      {:error, "Dynamic message."}
  """
  @spec bool_to_tuple(term(), term()) :: :ok | {:error, term()}
  def bool_to_tuple(falsy, error_or_fn) when falsy in [false, nil] do
    case error_or_fn do
      error_fn when is_function(error_fn) -> bool_to_tuple(falsy, error_or_fn.())
      {:error, _error} = error -> error
      error_detail -> {:error, error_detail}
    end
  end

  def bool_to_tuple(_truthy, _error), do: :ok

  @doc """
  Takes an ok/error tuple and a single arity function. In the event of an error,
  it is passed along. On an ok response, the function is called on the second
  element of the tuple.

  I was sick of including this function in basically every project I have ever
  worked in so here it is.

  ## Examples

      iex> maybe({:ok, 1}, fn num -> {:ok, num + 1} end)
      {:ok, 2}

      iex> maybe({:ok, 1}, fn -> {:ok, "ONE"} end)
      {:ok, "ONE"}

      iex> maybe({:error, :nan}, fn num -> {:ok, num + 1} end)
      {:error, :nan}
  """
  @spec maybe({:error | :ok, term()}, (term() -> term()) | (-> term())) :: term()
  def maybe({:ok, value}, ok_fn) when is_function(ok_fn, 1), do: ok_fn.(value)

  def maybe({:ok, _value}, ok_fn) when is_function(ok_fn, 0), do: ok_fn.()

  def maybe({:error, _} = error, _ok_fn), do: error

  @doc """
  How often do you just want the value from `{:ok, value}`? How often do you do
  this:

      ok_or_error |> then(fn {:ok, value} -> value end)

  This function is a quick way to turn pretty much any function into a bang
  version when there isn't one.

  Unlike the above example, this will raise `Praxis.Result.NotOkError` which is
  (hopefully) more useful.

  ## Examples

      iex> ok!({:ok, "value"})
      "value"

      iex> ok!({:error, :message})
      ** (Praxis.Result.NotOkError) Expected `{:ok, term}` and instead got: {:error, :message}
  """
  @spec ok!({:ok, term()} | term()) :: term()
  def ok!({:ok, value}), do: value

  def ok!(other), do: raise(NotOkError, other)

  @doc """
  Similar to `ok_or_error/2` but just returns `:error` for `nil` for patterns
  like `Map.fetch/2`.

  ## Examples

      iex> ok_or_error(nil)
      :error

      iex> ok_or_error(%{a: 1})
      {:ok, %{a: 1}}
  """
  @spec ok_or_error(term()) :: :error | {:ok, term()}
  def ok_or_error(nil), do: :error

  def ok_or_error(value), do: {:ok, value}

  @doc """
  A lot of functions follow a pattern of returning `nil` as a sort of "error"
  or "nothing" result with any other value being "ok." This results in a lot of
  this all over code:

      case result do
        nil -> {:error, :situational_error}
        value -> {:ok, value}
      end

  This function will wrap a `nil` in an error tuple with the provided `error`
  and wrap any other value in an ok tuple.

  ## Examples

      iex> ok_or_error(nil, :message)
      {:error, :message}

      iex> ok_or_error(%{a: 1}, :message)
      {:ok, %{a: 1}}

      iex> ok_or_error({:ok, 1}, :message)
      {:ok, {:ok, 1}} # Obviously, don't do this.
  """
  @spec ok_or_error(term(), term()) :: {:error | :ok, term()}
  def ok_or_error(nil, error), do: {:error, error}

  def ok_or_error(ok, _error), do: {:ok, ok}

  @doc """
  For a given result, returns ok as is but takes a single arity function to
  replace the error.

  This is obviously useful for replacing errors, but a common use case is
  taking atom enum style errors and turning them into strings or something a
  little more sophisticated like a dedicated error struct.

  ## Examples

      iex> replace_error({:ok, 1}, &to_string/1)
      {:ok, 1}

      iex> replace_error({:error, :invalid}, "is not valid")
      {:error, "is not valid"}

      iex> replace_error({:error, :invalid}, &to_string/1)
      {:error, "invalid"}
  """
  @spec replace_error({:error | :ok, term()}, term() | (term() -> term())) ::
          {:error | :ok, term()}
  def replace_error({:ok, _result} = ok, _error_fn), do: ok

  def replace_error({:error, error}, replacement) do
    replacement
    |> case do
      error_fn when is_function(error_fn, 1) -> error_fn.(error)
      term -> term
    end
    |> then(&{:error, &1})
  end
end
