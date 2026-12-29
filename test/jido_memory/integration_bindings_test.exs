defmodule Jido.Memory.IntegrationBindingsTest do
  use ExUnit.Case, async: true

  alias Jido.{Joi, Memory}
  alias Jido.Memory.Plugin

  defmodule ReadAccount do
    use Jido.Action, name: "read_integration_account", schema: Joi.object(%{key: Joi.string()})

    @impl true
    def run(%{key: key}, %{tenant: tenant}), do: {:ok, %{key: key, tenant: tenant}}
  end

  defmodule IndexLookup do
    use Jido.Flow,
      name: "lookup_integration_index",
      schema: Joi.object(%{key: Joi.string()})

    flow do
      step("read", action: ReadAccount, params: input())
      output(result("read"))
    end
  end

  defmodule SelectOperation do
    use Jido.Action, name: "select_test_memory_operation", schema: Joi.object(%{key: Joi.string()})

    @impl true
    def run(params, _context), do: {:ok, params}
  end

  defmodule InvokeIndex do
    use Jido.Action, name: "invoke_test_memory_index", schema: Joi.object(%{key: Joi.string()})

    @impl true
    def run(params, context) do
      with {:ok, target} <- Memory.operation(context, :index, :accounts, :search) do
        {:continue, params, target}
      end
    end
  end

  defmodule Review do
    use Jido.Flow, name: "review_bound_evidence", schema: Joi.object(%{key: Joi.string()})

    flow do
      await("approved", event: "test.memory.approved", match: %{key: input(:key)})
      output(result("approved"))
    end
  end

  defmodule SelectReview do
    use Jido.Action, name: "select_test_memory_review", schema: Joi.object(%{key: Joi.string()})

    @impl true
    def run(params, context) do
      with {:ok, target} <- Memory.operation(context, :index, :accounts, :review) do
        {:handoff, params, target}
      end
    end
  end

  defmodule BeginReview do
    use Jido.Flow, name: "begin_bound_review", schema: Joi.object(%{key: Joi.string()})

    flow do
      handoff("review", selector: SelectReview, params: input())
      output(result("review"))
    end
  end

  defmodule RetrieveEvidence do
    alias Jido.Memory.Actions.Access

    use Jido.Flow,
      name: "retrieve_bound_evidence",
      schema: Joi.object(%{key: Joi.string()}),
      output_schema: Joi.object(%{trace: Joi.map()})

    flow do
      step("source", action: Access, params: %{kind: :source, name: :accounts, operation: :read, input: input()})
      invoke("index", decision: SelectOperation, expander: InvokeIndex, params: input())
      step("graph", action: Access, params: %{kind: :graph, name: :relations, operation: :lookup, input: input()})

      output(%{trace: %{source: result("source"), index: result("index"), graph: result("graph")}})
    end
  end

  defmodule Agent do
    use Jido.Agent, name: "memory_integration_test", plugins: [Plugin]

    memory do
      source(:accounts, operations: [read: ReadAccount])
      index(:accounts, operations: [search: IndexLookup, review: Review])
      graph(:relations, operations: [lookup: ReadAccount])
    end

    routes do
      signal_source("/tests/memory/integration")

      route "test.memory.collect", RetrieveEvidence, as: :collect do
        state(:unchanged)
        reply("test.memory.evidence", from: output(:trace))
      end

      route "test.memory.review", BeginReview, as: :review do
        state(:unchanged)
      end
    end
  end

  test "a Turn uses the Agent's bindings and delivers trusted context to the target" do
    agent = Agent.instantiate!(id: "support")
    signal = Agent.collect_signal!(%{key: "AC-17"})
    expected = %{key: "AC-17", tenant: "north"}

    assert {:ok, _agent, [%{signal: %{data: trace}}]} = Agent.cmd(agent, signal, context: %{tenant: "north"})
    assert trace == %{source: expected, index: expected, graph: expected}
  end

  test "an unavailable operation fails before any target runs" do
    assert {:error, {:memory_operation_unavailable, :source, :accounts, :read}} =
             Memory.access(%{}, :source, :accounts, :read, %{key: "AC-17"})
  end

  test "immediate access directs Flow bindings to native invocation" do
    context = %{plugin_inputs: %{Plugin => %{prepared: %{bindings: %{index: %{accounts: %{search: IndexLookup}}}}}}}

    assert {:error, :memory_operation_requires_flow_dispatch} =
             Memory.access(context, :index, :accounts, :search, %{key: "AC-17"})
  end

  # The durable worker logs its recovery at startup.
  @tag :capture_log
  test "a bound Flow that waits can start as a durable root through a handoff" do
    instance = __MODULE__.Runtime

    start_supervised!(
      {Jido,
       name: instance,
       namespace: "tests/memory/integration",
       persistence: {Jido.Persistence.ETS, table: __MODULE__.Store}}
    )

    agent = Agent.instantiate!(id: "support-review")
    signal = Agent.review_signal!(%{key: "AC-17"})

    assert {:handoff, _agent, %Jido.Instruction{target: Review} = successor, []} = Agent.cmd(agent, signal)

    assert {:ok, %{state: :waiting, waits: [%{id: wait_id}], ref: ref}} =
             Jido.Durable.start(instance, successor, signal)

    approval = Jido.Signal.new!("test.memory.approved", %{key: "AC-17"}, source: "/tests/memory/integration")
    assert {:ok, %{state: :completed}} = Jido.Durable.signal(instance, ref, wait_id, approval)
  end

  test "invalid binding targets and empty operation maps fail during configuration" do
    assert {:error, _} = Plugin.normalize(%{collections: %{}, bindings: %{source: %{accounts: %{read: String}}}})
    assert {:error, _} = Plugin.normalize(%{collections: %{}, bindings: %{source: %{accounts: %{}}}})
  end

  test "a collection takes exactly one schema declaration" do
    source = """
    defmodule Jido.Memory.IntegrationBindingsTest.TwoSchemas do
      use Jido.Agent, name: "two_schemas", plugins: [Jido.Memory.Plugin]

      memory do
        collection :notes, max_entries: 2 do
          schema(Jido.Joi.object(%{note: Jido.Joi.string()}))
          schema(Jido.Joi.object(%{other: Jido.Joi.string()}))
        end
      end
    end
    """

    assert_raise ArgumentError, "A memory collection requires a single schema declaration", fn ->
      Code.compile_string(source)
    end
  end

  test "configuration errors name the declaration to fix" do
    notes = %{schema: Joi.object(%{note: Joi.string()}), max_entries: 2}
    read = %{collection: :notes, filters: [], expose: [:note], limit: 1}
    grants = fn flow, reads -> %{collections: %{notes: notes}, flow: flow, reads: reads} end

    cases = [
      {%{collections: %{}}, "Declare at least one memory collection, source, index, or graph"},
      {%{collections: %{}, bindings: []}, "Invalid memory bindings"},
      {%{collections: %{}, bindings: %{queue: %{accounts: %{read: ReadAccount}}}}, "Invalid memory binding"},
      {%{collections: %{}, bindings: %{source: %{accounts: %{"read" => ReadAccount}}}},
       "Invalid operation in memory binding :accounts"},
      {%{collections: %{notes: :notes}}, "Invalid memory collection :notes"},
      {%{collections: %{notes: %{notes | schema: Joi.string()}}},
       "Memory collection :notes requires a stored Joi object schema"},
      {%{collections: %{notes: %{schema: notes.schema, store: {String, %{}}}}},
       "Invalid store binding for memory collection :notes"},
      {grants.(ReadAccount, %{recent: read}), "Memory read grants require a Jido Flow"},
      {grants.(IndexLookup, %{}), "Declare a Flow with at least one memory read grant"},
      {grants.(IndexLookup, %{recent: %{read | collection: :missing}}),
       "Memory read :recent must name a collection and its supported fields"},
      {grants.(IndexLookup, %{recent: %{read | expose: []}}), "Invalid memory read grant :recent"}
    ]

    for {config, message} <- cases do
      assert {:error, error} = Plugin.normalize(config)
      assert Exception.message(error) =~ message, "#{inspect(config)} returned #{Exception.message(error)}"
    end

    assert {:ok, _} = Plugin.normalize(grants.(IndexLookup, %{recent: read}))
  end
end
