defmodule Jido.Memory.Store do
  @moduledoc """
  Read contract for an `external_collection`.

  An Agent author binds the adapter and its scope in a collection. Recall
  through this binding requires a live Agent Turn. The adapter returns
  complete records in newest-first order for the requested collection and
  scope. Filter before applying the result limit. The application owns writes
  and retention for the collection.
  """

  @typedoc "A recall request: exact `:where` values for declared fields and the record limit."
  @type query :: %{where: %{optional(atom()) => String.t() | number() | atom()}, limit: pos_integer()}

  @typedoc """
  The Turn's runtime context for access checks and connections.

  It holds the keys the host supplied with the Signal, such as `:ash`, and the
  Turn's `:agent_id`, `:turn_id`, `:signal` and `:trace_context`. It omits the
  Agent state, the Agent topology and the inputs of every plugin.
  """
  @type context :: map()

  # Turn context keys that expose Agent state or other plugins' data.
  @private_context [:agent_state, :agent_topology, :plugin_inputs]

  @doc "Checks the binding when the Agent module compiles."
  @callback validate_config(map()) :: :ok | {:error, term()}

  @doc """
  Returns up to `query.limit` records that match `query.where`, newest first.

  New options arrive as keys of `query`, so the callback arity stays fixed.
  """
  @callback recall(config :: map(), collection :: atom(), query(), context()) ::
              {:ok, [Jido.Memory.entry()]} | {:error, term()}

  @doc "Returns records like `c:recall/4`, with the filters and limit as separate arguments."
  @doc deprecated: "Implement recall/4, which takes one query map."
  @callback recall(map(), atom(), map(), pos_integer(), map()) ::
              {:ok, [Jido.Memory.entry()]} | {:error, term()}

  @doc "Lists the supported value filters. Omit this callback to support all declared fields."
  @callback filter_fields(map()) :: [atom()]
  @optional_callbacks recall: 4, recall: 5, filter_fields: 1

  @doc false
  @spec implemented?(module()) :: boolean()
  def implemented?(adapter) do
    Code.ensure_loaded?(adapter) and function_exported?(adapter, :validate_config, 1) and
      (function_exported?(adapter, :recall, 4) or function_exported?(adapter, :recall, 5))
  end

  @doc false
  @spec recall(module(), map(), atom(), query(), map()) :: term()
  def recall(adapter, config, collection, %{where: where, limit: limit} = query, context) do
    context = Map.drop(context, @private_context)

    if Code.ensure_loaded?(adapter) and function_exported?(adapter, :recall, 4),
      do: adapter.recall(config, collection, query, context),
      else: adapter.recall(config, collection, where, limit, context)
  end

  @doc false
  @spec validate_schema_fields(map(), [atom()]) :: :ok | {:error, :unknown_store_filter_field}
  def validate_schema_fields(%{store: {adapter, config}}, fields) do
    case filter_fields(adapter, config) do
      :all -> :ok
      supported -> if supported -- fields == [], do: :ok, else: {:error, :unknown_store_filter_field}
    end
  end

  @doc false
  @spec validate_filter_fields(map(), [atom()]) :: :ok | {:error, {:unsupported_store_filter, atom()}}
  def validate_filter_fields(%{store: {adapter, config}}, fields) do
    case filter_fields(adapter, config) do
      :all ->
        :ok

      supported ->
        case fields -- supported do
          [] -> :ok
          [field | _] -> {:error, {:unsupported_store_filter, field}}
        end
    end
  end

  def validate_filter_fields(_definition, _fields), do: :ok

  defp filter_fields(adapter, config) do
    if Code.ensure_loaded?(adapter) and function_exported?(adapter, :filter_fields, 1),
      do: adapter.filter_fields(config),
      else: :all
  end
end
