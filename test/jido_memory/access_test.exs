defmodule Jido.Memory.AccessTest do
  use ExUnit.Case, async: true

  alias Jido.{AgentServer, Joi, Memory}

  defmodule Juror do
    use Jido.Agent, name: "memory_juror", plugins: [Memory.Plugin]

    memory do
      collection :beliefs, max_entries: 2, put: true do
        schema(Joi.object(%{note: Joi.string()}))
      end

      collection :topics, max_entries: 2, put: true do
        schema(Joi.object(%{note: Joi.string(), topic: Joi.optional(Joi.string())}))
      end

      collection :internal, max_entries: 1 do
        schema(Joi.object(%{note: Joi.string()}))
      end
    end

    routes do
      signal_source("/tests/memory/juror")

      route "test.juror.read", as: :read do
        action %{}, schema: Joi.object(%{}), context: context do
          with {:ok, records} <- Memory.recall(context, :beliefs) do
            {:ok,
             %{
               records: records,
               latest: Memory.latest(context, :beliefs),
               writable: Memory.writable(context, :internal)
             }}
          end
        end

        state(:unchanged)
        reply("test.juror.records", from: output())
      end
    end
  end

  test "latest distinguishes no record from an unavailable collection" do
    agent = Juror.instantiate!(id: "first")
    assert :empty = Memory.latest(agent, :beliefs)
    assert {:error, {:unknown_collection, :unknown}} = Memory.latest(agent, :unknown)
    assert {:ok, next} = Memory.put(agent, :beliefs, "first", %{note: "Uncertain"})
    assert {:ok, %{note: "Uncertain"}} = Memory.latest(next, :beliefs)
    assert :empty = Memory.latest(agent, :beliefs)
    assert :empty = Memory.latest(Juror.instantiate!(id: "second"), :beliefs)
  end

  test "writes replace keys, keep the latest two records and preserve signal IDs" do
    agent = Juror.instantiate!(id: "ordered")
    assert {:ok, a} = Memory.put(agent, :beliefs, "a", %{note: "A"})
    assert {:ok, b} = Memory.put(a, :beliefs, "b", %{note: "B"})
    assert {:ok, signal} = Memory.put_signal(:beliefs, "a", %{note: "Revised A"})
    assert {:ok, revised, [%Memory.Directive.Remember{}]} = Juror.cmd(b, signal)
    assert {:ok, [%{key: "a", source_signal_id: source}, %{key: "b"}]} = Memory.recall(revised, :beliefs)
    assert source == signal.id
    assert {:ok, c} = Memory.put(revised, :beliefs, "c", %{note: "C"})
    assert {:ok, [%{key: "c"}, %{key: "a", value: %{note: "Revised A"}}]} = Memory.recall(c, :beliefs)
  end

  @tag requirement: "put writes only collections that opt in"
  test "a rejected write leaves the original agent unchanged" do
    agent = Juror.instantiate!(id: "guarded")
    assert {:error, _} = Memory.put(agent, :beliefs, "", %{note: "A"})
    assert {:error, _} = Memory.put(agent, :beliefs, "a", %{note: 42})
    assert {:error, {:put_disabled, :internal}} = Memory.put(agent, :internal, "a", %{note: "A"})
    assert {:ok, signal} = Memory.put_signal(:internal, "a", %{note: "A"})
    assert {:error, _} = Juror.cmd(agent, signal)
    assert :empty = Memory.latest(agent, :internal)
    assert :empty = Memory.latest(agent, :beliefs)
  end

  test "a filter on an optional field skips records without it" do
    agent = Juror.instantiate!(id: "topics")
    assert {:ok, agent} = Memory.put(agent, :topics, "tagged", %{note: "A", topic: "billing"})
    assert {:ok, agent} = Memory.put(agent, :topics, "untagged", %{note: "B"})

    assert {:ok, [%{key: "tagged"}]} = Memory.recall(agent, :topics, where: %{topic: "billing"})
    assert {:ok, [%{key: "untagged"}, %{key: "tagged"}]} = Memory.recall(agent, :topics)
  end

  test "an Action context reads the same records as the Agent it runs on" do
    assert {:ok, agent} = Memory.put(Juror.instantiate!(id: "context"), :beliefs, "a", %{note: "A"})
    assert {:ok, agent} = Memory.put(agent, :beliefs, "b", %{note: "B"})

    assert {:ok, _agent, [%{signal: reply}]} = Juror.cmd(agent, Juror.read_signal!(%{}))
    assert {:ok, records} = Memory.recall(agent, :beliefs)

    assert %{records: ^records, latest: {:ok, %{note: "B"}}, writable: {:error, {:put_disabled, :internal}}} =
             reply.data
  end

  test "recall needs an Agent or an Action context with the memory plugin" do
    assert {:error, :memory_unavailable} = Memory.recall(%{agent_state: %{}}, :beliefs)
    assert {:error, :memory_unavailable} = Memory.recall(%{agent_state: %{memory: %{}}, plugin_inputs: %{}}, :beliefs)
  end

  test "a running AgentServer commits the same Signal and rejects writes outside the grant" do
    start_supervised!({Jido, name: __MODULE__.Runtime})
    assert {:ok, server} = Jido.start_agent(__MODULE__.Runtime, Juror.instantiate!(id: "live"))
    assert :ok = AgentServer.await_ready(server)
    assert {:ok, signal} = Memory.put_signal(:beliefs, "a", %{note: "Committed"})
    assert {:ok, %{status: :committed}} = AgentServer.call(server, signal)
    assert {:ok, denied} = Memory.put_signal(:internal, "b", %{note: "Denied"})
    assert {:ok, %{status: :failed}} = AgentServer.call(server, denied)
    agent = AgentServer.snapshot(server).agent
    assert {:ok, %{note: "Committed"}} = Memory.latest(agent, :beliefs)
    assert {:ok, [%{source_signal_id: id}]} = Memory.recall(agent, :beliefs)
    assert id == signal.id
    assert :empty = Memory.latest(agent, :internal)
  end
end
