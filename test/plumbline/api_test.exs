# Plumbline requires Elixir 1.20. Older test lanes do not load it, so these
# contracts compile to nothing there and run only where Plumbline is available.
unless Code.ensure_loaded?(Plumbline.APICase) do
  defmodule Plumbline.APICase do
    @moduledoc false
    defmacro __using__(_opts), do: quote(do: import(Plumbline.APICase))
    defmacro public_api(_module, _block), do: nil
  end
end

defmodule Jido.Memory.PublicAPITest do
  use Plumbline.APICase, async: true

  public_api Jido.Memory do
    @function recall: 2
    @spec access(map(), :graph | :index | :source, atom(), atom(), map()) :: Jido.Exec.exec_result()
    @spec forget(atom(), String.t()) :: Jido.Memory.Directive.Forget.t()
    @spec latest(Jido.Agent.instance() | map(), atom()) :: :empty | {:error, term()} | {:ok, map()}
    @spec operation(map(), :graph | :index | :source, atom(), atom()) ::
            {:error, term()} | {:ok, module()}
    @spec put(Jido.Agent.instance(), atom(), String.t(), map()) ::
            {:error, term()} | {:ok, Jido.Agent.instance()}
    @spec put_signal(atom(), String.t(), map()) :: {:error, term()} | {:ok, Jido.Signal.t()}
    @spec recall(Jido.Agent.instance() | map(), atom(), keyword()) ::
            {:error, term()} | {:ok, [entry()]}
    @spec remember(atom(), String.t(), map()) :: Jido.Memory.Directive.Remember.t()
    @type entry() :: %{key: String.t(), value: map(), source_signal_id: String.t()}
  end

  public_api Jido.Memory.Actions.Access do
    @spec authoring_contract() :: map()
    @spec description() :: String.t() | nil
    @spec name() :: String.t()
    @spec output_schema() :: Jido.Action.schema()
    @spec run(map(), map()) :: Jido.Action.result()
    @spec schema() :: Jido.Action.schema()
    @spec validate_output(Jido.Action.Output.t() | map()) ::
            {:error, Jido.Error.ValidationError.t()} | {:ok, Jido.Action.Output.t() | map()}
    @spec validate_params(term()) :: {:error, term()} | {:ok, map()}
  end

  public_api Jido.Memory.Actions.Put do
    @spec authoring_contract() :: map()
    @spec description() :: String.t() | nil
    @spec name() :: String.t()
    @spec output_schema() :: Jido.Action.schema()
    @spec run(map(), map()) :: Jido.Action.result()
    @spec schema() :: Jido.Action.schema()
    @spec validate_output(Jido.Action.Output.t() | map()) ::
            {:error, Jido.Error.ValidationError.t()} | {:ok, Jido.Action.Output.t() | map()}
    @spec validate_params(term()) :: {:error, term()} | {:ok, map()}
  end

  public_api Jido.Memory.Actions.RecallForModel do
    @spec authoring_contract() :: map()
    @spec description() :: String.t() | nil
    @spec name() :: String.t()
    @spec output_schema() :: Jido.Action.schema()
    @spec run(map(), map()) :: Jido.Action.result()
    @spec schema() :: Jido.Action.schema()
    @spec validate_output(Jido.Action.Output.t() | map()) ::
            {:error, Jido.Error.ValidationError.t()} | {:ok, Jido.Action.Output.t() | map()}
    @spec validate_params(term()) :: {:error, term()} | {:ok, map()}
  end

  public_api Jido.Memory.Actions.RecallGranted do
    @spec authoring_contract() :: map()
    @spec description() :: String.t() | nil
    @spec name() :: String.t()
    @spec output_schema() :: Jido.Action.schema()
    @spec run(map(), map()) :: Jido.Action.result()
    @spec schema() :: Jido.Action.schema()
    @spec validate_output(Jido.Action.Output.t() | map()) ::
            {:error, Jido.Error.ValidationError.t()} | {:ok, Jido.Action.Output.t() | map()}
    @spec validate_params(term()) :: {:error, term()} | {:ok, map()}
  end

  public_api Jido.Memory.DSL do
    @macro memory: 2
  end

  public_api Jido.Memory.Directive.Forget do
    @struct collection: :required, key: :required
    @type t() :: %Jido.Memory.Directive.Forget{collection: atom(), key: String.t()}
  end

  public_api Jido.Memory.Directive.Remember do
    @struct collection: :required, key: :required, value: :required
    @type t() :: %Jido.Memory.Directive.Remember{collection: atom(), key: String.t(), value: map()}
  end

  public_api Jido.Memory.Plugin do
    @function decode_authoring_data: 2
    @function encode_authoring_data: 2
    @function endpoint_kinds: 0
    @function endpoints: 1
    @function id: 0
    @function verify: 2
    @function verify_connection: 2
    @function vsn: 0
    @macro memory: 1
  end

  public_api Jido.Memory.Store do
    @callback filter_fields(map()) :: [atom()]
    @callback recall(config :: map(), collection :: atom(), query(), context()) ::
                {:error, term()} | {:ok, [Jido.Memory.entry()]}
    @callback recall(map(), atom(), map(), pos_integer(), map()) ::
                {:error, term()} | {:ok, [Jido.Memory.entry()]}
    @callback validate_config(map()) :: :ok | {:error, term()}
    @optional_callbacks filter_fields: 1
    @optional_callbacks recall: 4
    @optional_callbacks recall: 5
    @type context() :: map()
    @type query() :: %{
            where: %{optional(atom()) => String.t() | atom() | number()},
            limit: pos_integer()
          }
  end

  public_api Jido.Memory.Store.Ash do
    @spec delete(map(), atom(), String.t(), map()) :: :ok | {:error, term()}
    @spec get(map(), atom(), String.t(), map()) :: {:error, term()} | {:ok, Jido.Memory.entry() | nil}
    @spec put(map(), atom(), Jido.Memory.entry(), map()) ::
            {:error, term()} | {:ok, Jido.Memory.entry()}
  end

  public_api Jido.Memory.Store.ETS do
    @function child_spec: 1
    @spec delete(map(), atom(), String.t()) :: :ok | {:error, term()}
    @spec put(map(), atom(), Jido.Memory.entry()) :: {:error, term()} | {:ok, Jido.Memory.entry()}
    @spec start_link(keyword()) :: GenServer.on_start()
  end
end
