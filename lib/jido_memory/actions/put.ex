defmodule Jido.Memory.Actions.Put do
  @moduledoc "Emits one Remember directive for a collection that accepts write Signals."
  alias Jido.{Joi, Memory}
  alias Jido.Memory.Actions.Identifier

  use Jido.Action,
    name: "jido_memory_put",
    schema: Joi.object(%{collection: Identifier.schema(), key: Joi.string(), value: Joi.map()})

  @doc false
  @spec signal_type() :: String.t()
  def signal_type, do: "jido.memory.put"

  @impl true
  def run(%{collection: collection, key: key, value: value}, context) do
    with :ok <- Memory.writable(context, collection) do
      {:ok, context.agent_state, [Memory.remember(collection, key, value)]}
    end
  end
end
