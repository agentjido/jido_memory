defmodule Jido.Memory.Actions.RecallParams do
  @moduledoc false

  alias Jido.Joi
  alias Jido.Memory.Actions.Identifier

  # RecallGranted and RecallForModel share these parameters. Keeping them in a
  # leaf module lets RecallForModel extend them without a compile-time call to
  # RecallGranted, which depends on the Plugin at runtime.
  @doc "Builds the parameter schema for a granted recall."
  @spec schema() :: Joi.schema()
  def schema do
    Joi.object(%{
      grant: Identifier.schema(),
      where: Joi.map() |> Joi.default(%{}),
      enabled: Joi.boolean() |> Joi.default(true)
    })
  end
end
