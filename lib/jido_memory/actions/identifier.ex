defmodule Jido.Memory.Actions.Identifier do
  @moduledoc false

  alias Jido.Joi

  # Joi.atom() has no JSON Schema encoder. Keep the atom check at runtime
  # without converting user input to atoms.
  @doc "Builds the schema for a memory binding, operation, or grant name."
  @spec schema() :: Joi.schema()
  def schema do
    Joi.any(description: "An Elixir atom", typespec: quote(do: atom()))
    |> Joi.refine({__MODULE__, :validate_atom, []})
  end

  @doc "Checks the identifier without converting it to an atom."
  @spec validate_atom(term(), keyword()) :: :ok | {:error, String.t()}
  def validate_atom(value, _opts) when is_atom(value), do: :ok
  def validate_atom(_value, _opts), do: {:error, "expected an atom"}
end
