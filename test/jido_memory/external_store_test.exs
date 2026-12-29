defmodule Jido.Memory.ExternalStoreTest do
  use ExUnit.Case, async: true

  alias Jido.{AgentServer, Joi, Memory}
  alias Jido.Memory.Plugin
  alias Jido.Memory.Store.ETS

  @binding %{name: __MODULE__.Owner, scope: "support"}
  @record %{key: "T-17", value: %{summary: "Refunded"}, source_signal_id: "resolved-17"}

  defmodule ExternalAgent do
    use Jido.Agent, name: "external_memory_test", plugins: [Plugin]

    memory do
      external_collection :resolutions, store: {ETS, %{name: Jido.Memory.ExternalStoreTest.Owner, scope: "support"}} do
        schema(Joi.object(%{summary: Joi.string()}))
      end
    end

    routes do
      signal_source("/tests/memory/external")

      route "test.external.read", as: :read do
        action %{}, schema: Joi.object(%{}), context: context do
          with {:ok, records} <- Memory.recall(context, :resolutions), do: {:ok, %{records: records}}
        end

        state(:unchanged)
        reply("test.external.records", from: output())
      end

      route "test.external.write", as: :write do
        action %{}, schema: Joi.object(%{}), context: context do
          {:ok, context.agent_state, [Memory.remember(:resolutions, "T-18", %{summary: "New"})]}
        end
      end
    end
  end

  @tag requirement: "external collections are read-only"
  test "an external collection is read-only and returns only canonical record fields" do
    start_supervised!({ETS, name: @binding.name})
    start_supervised!({Jido, name: __MODULE__.Runtime})

    agent = ExternalAgent.instantiate!(id: "support")
    assert agent.state.memory == %{}
    assert {:error, :live_memory_required} = Memory.recall(agent, :resolutions)

    assert {:ok, server} = Jido.start_agent(__MODULE__.Runtime, agent)
    assert :ok = AgentServer.await_ready(server)
    assert {:ok, _} = ETS.put(@binding, :resolutions, Map.put(@record, :metadata, "internal"))

    assert {:ok, %{reply: %{data: %{records: [@record]}}}} =
             AgentServer.call(server, ExternalAgent.read_signal!(%{}))

    assert {:ok, %{status: :failed, error: error}} =
             AgentServer.call(server, ExternalAgent.write_signal!(%{}))

    assert inspect(error) =~ "external_memory_write_requires_host"

    assert {:ok, %{reply: %{data: %{records: [@record]}}}} =
             AgentServer.call(server, ExternalAgent.read_signal!(%{}))
  end

  defmodule ReplyStore do
    @moduledoc false
    @behaviour Jido.Memory.Store

    @impl true
    def validate_config(%{reply: _}), do: :ok

    @impl true
    def recall(%{reply: reply}, _collection, _query, _context), do: reply
  end

  defmodule UntrustedStoreAgent do
    use Jido.Agent, name: "untrusted_store_test", plugins: [Plugin]

    @record %{key: "T-17", value: %{summary: "Refunded"}, source_signal_id: "resolved-17"}

    memory do
      external_collection :bare_ok, store: {ReplyStore, %{reply: :ok}} do
        schema(Joi.object(%{summary: Joi.string()}))
      end

      external_collection :not_a_list, store: {ReplyStore, %{reply: {:ok, %{key: "T-17"}}}} do
        schema(Joi.object(%{summary: Joi.string()}))
      end

      external_collection :paged, store: {ReplyStore, %{reply: {:ok, [], "next-page"}}} do
        schema(Joi.object(%{summary: Joi.string()}))
      end

      external_collection :over_limit, store: {ReplyStore, %{reply: {:ok, [@record, %{@record | key: "T-18"}]}}} do
        schema(Joi.object(%{summary: Joi.string()}))
      end

      external_collection :wrong_schema, store: {ReplyStore, %{reply: {:ok, [%{@record | value: %{summary: 17}}]}}} do
        schema(Joi.object(%{summary: Joi.string()}))
      end

      external_collection :valid, store: {ReplyStore, %{reply: {:ok, [@record]}}} do
        schema(Joi.object(%{summary: Joi.string()}))
      end
    end

    routes do
      signal_source("/tests/memory/untrusted")

      route "test.untrusted.latest", as: :latest do
        action %{}, schema: Joi.object(%{}), context: context do
          {:ok,
           %{
             results:
               Map.new(
                 [:bare_ok, :not_a_list, :paged, :over_limit, :wrong_schema, :valid],
                 &{&1, Memory.latest(context, &1)}
               )
           }}
        end

        state(:unchanged)
        reply("test.untrusted.results", from: output())
      end
    end
  end

  @tag requirement: "recall returns only validated store records"
  test "recall rejects a store reply that is not a valid record list" do
    start_supervised!({Jido, name: __MODULE__.UntrustedRuntime})

    assert {:ok, server} =
             Jido.start_agent(__MODULE__.UntrustedRuntime, UntrustedStoreAgent.instantiate!(id: "untrusted"))

    assert :ok = AgentServer.await_ready(server)

    assert {:ok, %{reply: %{data: %{results: results}}}} =
             AgentServer.call(server, UntrustedStoreAgent.latest_signal!(%{}))

    assert results == %{
             bare_ok: {:error, :invalid_store_records},
             not_a_list: {:error, :invalid_store_records},
             paged: {:error, :invalid_store_records},
             over_limit: {:error, :invalid_store_records},
             wrong_schema: {:error, :invalid_store_records},
             valid: {:ok, %{summary: "Refunded"}}
           }
  end

  defmodule ProbeStore do
    @moduledoc false
    @behaviour Jido.Memory.Store

    @impl true
    def validate_config(%{probe: probe}) when is_atom(probe), do: :ok

    @impl true
    def recall(%{probe: probe}, collection, query, context) do
      send(probe, {:recall4, collection, query, context})
      {:ok, []}
    end
  end

  defmodule LegacyStore do
    @moduledoc false
    @behaviour Jido.Memory.Store

    @impl true
    def validate_config(%{probe: probe}) when is_atom(probe), do: :ok

    @impl true
    def recall(%{probe: probe}, _collection, where, limit, _context) do
      send(probe, {:recall5, where, limit})
      {:ok, [%{key: "T-1", value: %{summary: "Legacy"}, source_signal_id: "legacy-1"}]}
    end
  end

  defmodule ProbeAgent do
    use Jido.Agent, name: "probe_store_test", plugins: [Plugin]

    memory do
      external_collection :probed, store: {ProbeStore, %{probe: :external_store_probe}} do
        schema(Joi.object(%{summary: Joi.string()}))
      end

      external_collection :legacy, store: {LegacyStore, %{probe: :external_store_probe}} do
        schema(Joi.object(%{summary: Joi.string()}))
      end
    end

    routes do
      signal_source("/tests/memory/probe")

      route "test.probe.read", as: :read do
        action %{}, schema: Joi.object(%{}), context: context do
          with {:ok, _} <- Memory.recall(context, :probed, where: %{summary: "Refunded"}, limit: 3),
               {:ok, legacy} <- Memory.recall(context, :legacy, limit: 2) do
            {:ok, %{legacy: legacy}}
          end
        end

        state(:unchanged)
        reply("test.probe.records", from: output())
      end
    end
  end

  test "a store receives one query map and the host context without Agent or plugin data" do
    Process.register(self(), :external_store_probe)
    start_supervised!({Jido, name: __MODULE__.ProbeRuntime})
    assert {:ok, server} = Jido.start_agent(__MODULE__.ProbeRuntime, ProbeAgent.instantiate!(id: "probe"))
    assert :ok = AgentServer.await_ready(server)

    assert {:ok, %{reply: %{data: %{legacy: [%{key: "T-1"}]}}}} =
             AgentServer.call(server, ProbeAgent.read_signal!(%{}), context: %{tenant: "north"})

    assert_received {:recall4, :probed, %{where: %{summary: "Refunded"}, limit: 3}, context}
    assert %{tenant: "north", agent_id: "probe"} = context
    refute Map.has_key?(context, :agent_state)
    refute Map.has_key?(context, :plugin_inputs)
    refute Map.has_key?(context, :agent_topology)

    # Adapters written against the deprecated recall/5 callback keep working.
    assert_received {:recall5, %{}, 2}
  end

  test "ETS write helpers take the collection binding and return the stored record" do
    start_supervised!({ETS, name: @binding.name})
    assert {:ok, @record} = ETS.put(@binding, :resolutions, @record)
    assert {:ok, [@record]} = ETS.recall(@binding, :resolutions, %{where: %{}, limit: 1}, %{})
    assert :ok = ETS.delete(@binding, :resolutions, @record.key)
    assert {:ok, []} = ETS.recall(@binding, :resolutions, %{where: %{}, limit: 1}, %{})

    # The deprecated positional forms still write and delete the same record.
    # A runtime module reference keeps the compiler's deprecation warning out of the test.
    legacy = Module.concat([ETS])
    assert :ok = legacy.put(@binding.name, @binding.scope, :resolutions, @record)
    assert {:ok, [@record]} = legacy.recall(@binding, :resolutions, %{}, 1, %{})
    assert :ok = legacy.delete(@binding.name, @binding.scope, :resolutions, @record.key)
    assert {:ok, []} = ETS.recall(@binding, :resolutions, %{where: %{}, limit: 1}, %{})
  end

  test "external collections reject an Agent-state retention limit" do
    collection = %{schema: Joi.object(%{summary: Joi.string()}), max_entries: 2, store: {ETS, @binding}}
    assert {:error, _} = Plugin.normalize(%{collections: %{resolutions: collection}})
  end

  test "ETS matches the exact collection, including names that resemble match patterns" do
    start_supervised!({ETS, name: @binding.name})
    other = %{key: "T-18", value: %{summary: "Other"}, source_signal_id: "resolved-18"}
    assert {:ok, _} = ETS.put(@binding, :resolutions, @record)
    assert {:ok, _} = ETS.put(%{@binding | scope: "other_scope"}, :_, other)

    for name <- [:_, :"$1"] do
      assert {:ok, _} = ETS.put(@binding, name, other)
      assert {:ok, [^other]} = ETS.recall(@binding, name, %{where: %{}, limit: 10}, %{})
    end
  end

  test "ETS rejects malformed records before a write can affect recall" do
    start_supervised!({ETS, name: @binding.name})
    assert {:ok, _} = ETS.put(@binding, :resolutions, @record)

    for key <- ["", String.duplicate("a", 257), <<255>>] do
      assert {:error, :invalid_key} = ETS.put(@binding, :resolutions, %{@record | key: key})
    end

    assert {:error, :invalid_record} = ETS.put(@binding, :resolutions, %{key: "incomplete"})
    assert {:ok, [@record]} = ETS.recall(@binding, :resolutions, %{where: %{}, limit: 10}, %{})
  end

  test "ETS filters before the limit, replaces old values, and deletes by scoped key" do
    start_supervised!({ETS, name: @binding.name})
    newer = %{@record | key: "T-18", value: %{summary: "Denied"}}
    updated = %{@record | value: %{summary: "Refunded", approved: true}}

    assert {:ok, _} = ETS.put(@binding, :resolutions, @record)
    assert {:ok, _} = ETS.put(@binding, :resolutions, newer)
    assert {:ok, [@record]} = ETS.recall(@binding, :resolutions, %{where: %{summary: "Refunded"}, limit: 1}, %{})

    assert {:ok, _} = ETS.put(@binding, :resolutions, updated)
    assert {:ok, _} = ETS.put(%{@binding | scope: "other_scope"}, :resolutions, @record)
    assert {:ok, [^updated, ^newer]} = ETS.recall(@binding, :resolutions, %{where: %{}, limit: 10}, %{})
    assert :ok = ETS.delete(@binding, :resolutions, updated.key)
    assert {:ok, [^newer]} = ETS.recall(@binding, :resolutions, %{where: %{}, limit: 10}, %{})

    assert {:ok, [@record]} =
             ETS.recall(%{@binding | scope: "other_scope"}, :resolutions, %{where: %{}, limit: 10}, %{})
  end

  test "ETS distinguishes a stopped owner from an invalid binding" do
    assert :ok = ETS.validate_config(Map.put(@binding, :timeout, 50))

    for invalid <- [%{@binding | scope: ""}, Map.put(@binding, :timeout, 0), Map.put(@binding, :extra, 1)] do
      assert {:error, :invalid_ets_binding} = ETS.validate_config(invalid)
    end

    assert {:error, :store_unavailable} = ETS.recall(@binding, :resolutions, %{where: %{}, limit: 1}, %{})
  end

  test "a timed-out write can still apply and has a different result from a read timeout" do
    owner = start_supervised!({ETS, name: @binding.name})
    binding = Map.put(@binding, :timeout, 50)
    assert :ok = :sys.suspend(owner)

    try do
      assert {:error, :write_outcome_unknown} = ETS.put(binding, :resolutions, @record)
      assert {:error, :store_timeout} = ETS.recall(binding, :resolutions, %{where: %{}, limit: 1}, %{})
    after
      assert :ok = :sys.resume(owner)
    end

    assert {:ok, [@record]} = ETS.recall(@binding, :resolutions, %{where: %{}, limit: 1}, %{})
  end
end
