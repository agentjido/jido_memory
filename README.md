# Jido Memory

[![Hex.pm](https://img.shields.io/hexpm/v/jido_memory.svg)](https://hex.pm/packages/jido_memory)
[![Hex Docs](https://img.shields.io/badge/hex-docs-lightgreen.svg)](https://hexdocs.pm/jido_memory/)
[![CI](https://github.com/agentjido/jido_memory/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/agentjido/jido_memory/actions/workflows/ci.yml)
[![License](https://img.shields.io/hexpm/l/jido_memory.svg)](https://github.com/agentjido/jido_memory/blob/main/LICENSE)
[![Ecosystem](https://img.shields.io/badge/ecosystem-jido.run-0ea5e9.svg)](https://jido.run/ecosystem)
[![Discord](https://img.shields.io/badge/discord-join-5865F2.svg?logo=discord&logoColor=white)](https://jido.run/discord)

Jido Memory is an Elixir library for developers whose Jido agents must
remember facts, preferences, and events between turns. It gives each agent a
memory plugin and one runtime API to store, filter, and forget structured
records in ETS, Redis, or Postgres, so agents stop inventing their own memory
shapes and storage code.

Jido Memory adds searchable memory to Jido agents and requires Jido 2.x.

[Documentation](https://hexdocs.pm/jido_memory/1.0.1/) · [Jido ecosystem](https://jido.run/ecosystem)

> **Status:** This README documents Jido Memory 1.0.1, the current Hex
> release, for Jido 2.x. The `main` branch is developing 2.0.0 for Jido v3,
> which is not yet on Hex and replaces this API. Use 1.0.1 with Jido 2.x. To
> evaluate 2.0 with Jido v3, read the
> [2.0 preview guide](https://github.com/agentjido/jido_memory/blob/main/guides/jido_memory_2_preview.md).

## Why Jido Memory?

Jido 2.x reserves an agent's `:__memory__` state slot for memory, but its
default plugin keeps a plain map inside the agent: no record search, and
nothing outlives the agent process. Without a shared package, each agent
invents its own record shape, storage wiring, and lookup rules. Jido Memory
fills that slot with one record format, one query API, and swappable storage:

- **Memory as agent Signals.** The plugin adds `remember`, `retrieve`, and
  `forget` routes to any agent. See the [Quick start](#quick-start).
- **Structured queries.** Filter by class, kind, tags, text, and time, with
  expiry and deletion. See [Filter, expire, and forget records](#filter-expire-and-forget-records).
- **Domain behavior on top.** Your own Actions read memory through the same
  runtime. See [Answer from memory in your own Action](#answer-from-memory-in-your-own-action).
- **Private or shared memory.** Give each agent its own namespace, or let a
  team of agents share one. See [Share memory between agents](#share-memory-between-agents).
- **An automatic event trail.** Capture selected Signals as records without
  writing them by hand. See [Record agent events automatically](#record-agent-events-automatically).
- **Storage you can swap.** Move from ETS to Redis or Postgres by changing the
  plugin's store. See [Keep memory in Redis](#keep-memory-in-redis).

## Installation

Jido Memory 1.0.1 requires Elixir 1.18 or later and Jido 2.3 or later in the
2.x line. Add it to `deps/0` in `mix.exs`; Mix installs a compatible Jido:

```elixir
def deps do
  [
    {:jido_memory, "~> 1.0"}
  ]
end
```

Run `mix deps.get`. The default ETS store needs no other setup. A project that
already depends on a Jido 3.0 beta can't resolve 1.0.1; see the status note
above.

## Quick start

This script gives an agent memory, stores two records through Signals, and
reads one back. It runs locally with no external service. Save it as
`quickstart.exs` in your project and run `mix run quickstart.exs`.

```elixir
defmodule MyApp.SupportAgent do
  use Jido.Agent,
    name: "support_agent",
    default_plugins: %{
      __memory__:
        {Jido.Memory.BasicPlugin, %{store: {Jido.Memory.Store.ETS, [table: :support_memory]}}}
    }
end

alias Jido.Memory.RetrieveResult
alias Jido.Signal

# The process that creates an ETS table owns it, so create it before agents start.
:ok = Jido.Memory.Store.ETS.ensure_ready(table: :support_memory)
{:ok, _} = Jido.start(name: MyApp.Jido)
{:ok, pid} = Jido.AgentServer.start_link(agent: MyApp.SupportAgent, id: "agent-1", jido: MyApp.Jido)

remember = fn text, tags ->
  Signal.new!("remember", %{class: :semantic, kind: :preference, text: text, tags: tags})
end

{:ok, _} = Jido.AgentServer.call(pid, remember.("Prefers concise answers", ["preferences"]))
{:ok, _} = Jido.AgentServer.call(pid, remember.("On the Pro plan", ["billing"]))
{:ok, agent} = Jido.AgentServer.call(pid, Signal.new!("retrieve", %{tags_any: ["preferences"]}))

agent.state.memory_result |> RetrieveResult.records() |> Enum.map(& &1.text) |> IO.inspect()
#=> ["Prefers concise answers"]
IO.inspect(agent.state.__memory__.namespace)
#=> "agent:agent-1"
```

The plugin replaces Jido's default memory plugin in the `:__memory__` slot. Each
`remember` call stores a record and sets `last_memory_id` in the agent state;
`retrieve` puts a `Jido.Memory.RetrieveResult` under `memory_result`. Records
live under the agent's namespace, `agent:agent-1`.

In 1.0.1 the routes are named `remember`, `retrieve`, and `forget`. The 1.0.1
guides call them `memory.remember` and so on, but those names have no route
and return a routing error.

## How it works

An agent never talks to storage directly. Each memory call passes through
four layers:

```text
Signal or your Action
  -> Jido.Memory.BasicPlugin   (agent state: namespace and store)
  -> Jido.Memory.Runtime       (resolves the provider from the agent)
  -> Jido.Memory.Provider.Basic (normalizes, filters, and orders records)
  -> Jido.Memory.Store          (ETS, Redis, or Postgres)
```

- **Record**: one memory, a `Jido.Memory.Record` with a `class` (`:episodic`,
  `:semantic`, `:procedural`, or `:working`), an open `kind` atom, `text`,
  `tags`, structured `content`, `metadata`, `observed_at`, and an optional
  `expires_at`, both in milliseconds.
- **Namespace**: the partition a record belongs to, such as `agent:agent-1`
  or `shared:team`. Every read and write is scoped to one namespace.
- **BasicPlugin**: mounts on the agent, derives the namespace, prepares the
  store, and keeps only that small configuration in `agent.state.__memory__`.
  The records themselves live in the store.
- **Runtime**: `Jido.Memory.Runtime` is the API that Actions, scripts, and the
  plugin's routes call: `remember/3`, `get/3`, `retrieve/3`, `forget/3`,
  `prune_expired/2`, and more. It accepts an agent, an Action context, or
  explicit provider options.
- **Provider**: the memory engine behind the runtime. Core ships `:basic`,
  which stores records through a `Jido.Memory.Store`, and `:redis`.
- **Store**: persistence only. ETS is the default.

Your application owns the store's lifecycle (the ETS table's owner process,
the Redis connection, or the Ecto repo and its table), the Actions that turn
memory into behavior, and which Signals are captured. Jido Memory owns record
validation and IDs, namespaces, indexing, filtering, and ordering.
[Using Jido.Memory](https://hexdocs.pm/jido_memory/1.0.1/using_jido_memory.html)
walks through each layer.

## Examples

Each example runs against 1.0.1 with Jido 2.4. Save it as a script in your
project and run it with `mix run <file>`. Only the Redis example needs a
service.

### Filter, expire, and forget records

`Jido.Memory.Runtime` works on an agent value, so you can use memory without
starting a process, such as in tests. This script writes three records to an
ETS table and leaves no other state. Save it as `filters.exs`.

```elixir
defmodule Notes.Agent do
  use Jido.Agent,
    name: "notes_agent",
    default_plugins: %{
      __memory__: {Jido.Memory.BasicPlugin, %{store: {Jido.Memory.Store.ETS, [table: :notes]}}}
    }
end

alias Jido.Memory.{RetrieveResult, Runtime}

agent = Notes.Agent.new(id: "notes-1")
now = System.system_time(:millisecond)

{:ok, _} = Runtime.remember(agent, %{class: :semantic, kind: :fact, text: "Ships from Austin",
  tags: ["shipping"], observed_at: now - 3_000})
{:ok, call} = Runtime.remember(agent, %{class: :episodic, kind: :call, text: "Asked about a late order",
  tags: ["shipping", "support"], observed_at: now - 2_000})
{:ok, _} = Runtime.remember(agent, %{class: :working, kind: :note, text: "Draft reply pending",
  tags: ["support"], observed_at: now - 1_000, expires_at: now})

texts = fn query ->
  {:ok, result} = Runtime.retrieve(agent, query)
  Enum.map(RetrieveResult.records(result), & &1.text)
end

IO.inspect(texts.(%{tags_any: ["shipping"], order: :asc}))
#=> ["Ships from Austin", "Asked about a late order"]
IO.inspect(texts.(%{classes: [:episodic], tags_all: ["shipping", "support"]}))
#=> ["Asked about a late order"]
IO.inspect(texts.(%{tags_any: ["support"]}))
#=> ["Asked about a late order"]
IO.inspect(texts.(%{since: now - 2_500, text_contains: "AUSTIN"}))
#=> []

{:ok, true} = Runtime.forget(agent, call.id)
IO.inspect(Runtime.get(agent, call.id))
#=> {:error, :not_found}
```

The third query skips "Draft reply pending" because it had already expired.
`text_contains` is a case-insensitive substring match, and the fourth query
finds nothing because "Ships from Austin" is older than `since`. Results are
newest first unless you pass `order: :asc`.
[Basic Provider](https://hexdocs.pm/jido_memory/1.0.1/basic_provider.html)
covers retrieval order, `prune_expired/2`, ingest, and explanations.

### Answer from memory in your own Action

Most agents need domain behavior, not raw `retrieve` calls. An Action reads
memory with `Runtime.retrieve(context, query)`: the context carries the agent,
so the runtime finds its namespace and store. This script starts an agent
process and writes to an ETS table. Save it as `concierge.exs`.

```elixir
defmodule Concierge.LookupPreferences do
  use Jido.Action,
    name: "lookup_preferences",
    schema: [topic: [type: :string, required: true]]

  alias Jido.Memory.{RetrieveResult, Runtime}

  @impl true
  def run(%{topic: topic}, context) do
    with {:ok, result} <- Runtime.retrieve(context, %{tags_any: ["preferences"], text_contains: topic}) do
      {:ok, %{preferences: Enum.map(RetrieveResult.records(result), & &1.text)}}
    end
  end
end

defmodule Concierge.Agent do
  use Jido.Agent,
    name: "concierge",
    schema: [preferences: [type: {:list, :string}, default: []]],
    signal_routes: [{"preferences.lookup", Concierge.LookupPreferences}],
    default_plugins: %{
      __memory__: {Jido.Memory.BasicPlugin, %{store: {Jido.Memory.Store.ETS, [table: :concierge]}}}
    }
end

alias Jido.Signal

:ok = Jido.Memory.Store.ETS.ensure_ready(table: :concierge)
{:ok, _} = Jido.start(name: Concierge.Jido)
{:ok, pid} = Jido.AgentServer.start_link(agent: Concierge.Agent, id: "guest-42", jido: Concierge.Jido)

for text <- ["Window seat on flights", "Aisle seat at the theater", "Vegetarian meals"] do
  signal = Signal.new!("remember", %{class: :semantic, kind: :preference, text: text, tags: ["preferences"]})
  {:ok, _} = Jido.AgentServer.call(pid, signal)
end

{:ok, agent} = Jido.AgentServer.call(pid, Signal.new!("preferences.lookup", %{topic: "seat"}))
IO.inspect(Enum.sort(agent.state.preferences))
#=> ["Aisle seat at the theater", "Window seat on flights"]
```

The Action's result became agent state, and the agent's own route sits next to
the plugin's routes. The same Action works as a tool for an AI agent: the
[repository example](https://github.com/agentjido/jido_memory/blob/v1.0.1/examples/README.md)
exposes a memory lookup to a `jido_ai` ReAct agent.

### Share memory between agents

By default each agent gets its own `agent:<id>` namespace. Set
`namespace_mode: :shared` to give several agents one pool. This script uses two
agent values and one ETS table. Save it as `shared.exs`.

```elixir
defmodule Team.Triage do
  use Jido.Agent,
    name: "triage",
    default_plugins: %{
      __memory__:
        {Jido.Memory.BasicPlugin,
         %{store: {Jido.Memory.Store.ETS, [table: :team]}, namespace_mode: :shared, shared_namespace: "support"}}
    }
end

defmodule Team.Billing do
  use Jido.Agent,
    name: "billing",
    default_plugins: %{
      __memory__:
        {Jido.Memory.BasicPlugin,
         %{store: {Jido.Memory.Store.ETS, [table: :team]}, namespace_mode: :shared, shared_namespace: "support"}}
    }
end

alias Jido.Memory.{RetrieveResult, Runtime}

triage = Team.Triage.new(id: "triage-1")
billing = Team.Billing.new(id: "billing-1")

{:ok, _} = Runtime.remember(triage, %{class: :episodic, kind: :handoff, text: "Customer 881 was double charged"})
{:ok, result} = Runtime.retrieve(billing, %{text_contains: "double charged"})

IO.inspect({billing.state.__memory__.namespace, Enum.map(RetrieveResult.records(result), & &1.text)})
#=> {"shared:support", ["Customer 881 was double charged"]}
```

Billing read what Triage wrote because both agents resolve to
`shared:support`. Per-agent mode keeps agents isolated even when they share a
store, because every query is scoped to one namespace.

### Record agent events automatically

The plugin can store selected Signals as records while the agent handles them.
`capture_signal_patterns` picks the Signal types, and `capture_rules` sets the
class, kind, and tags for each one. This script starts an agent process and
writes to an ETS table. Save it as `capture.exs`.

```elixir
defmodule Helpdesk.Agent do
  use Jido.Agent,
    name: "helpdesk",
    signal_routes: [{"ticket.opened", Jido.Actions.Control.Noop}],
    default_plugins: %{
      __memory__:
        {Jido.Memory.BasicPlugin,
         %{
           store: {Jido.Memory.Store.ETS, [table: :helpdesk]},
           capture_signal_patterns: ["ticket.*"],
           capture_rules: %{"ticket.opened" => %{class: :episodic, kind: :event, tags: ["ticket"]}}
         }}
    }
end

alias Jido.Memory.{RetrieveResult, Runtime}

:ok = Jido.Memory.Store.ETS.ensure_ready(table: :helpdesk)
{:ok, _} = Jido.start(name: Helpdesk.Jido)
{:ok, pid} = Jido.AgentServer.start_link(agent: Helpdesk.Agent, id: "desk-1", jido: Helpdesk.Jido)

opened = Jido.Signal.new!("ticket.opened", %{subject: "Refund request"}, source: "/helpdesk")
{:ok, agent} = Jido.AgentServer.call(pid, opened)

{:ok, result} = Runtime.retrieve(agent, %{tags_any: ["ticket"]})
[record] = RetrieveResult.records(result)
IO.inspect(Map.take(record, [:class, :kind, :tags, :content, :source]))
#=> %{source: "/helpdesk", kind: :event, tags: ["signal", "ticket.opened", "ticket"],
#=>   class: :episodic, content: %{subject: "Refund request"}}
```

The record keeps the Signal's data and source, and the rule's tags join the
default `signal` and type tags. The `Noop` route only lets the call succeed:
capture runs before routing, so a matching Signal is stored even when the agent
has no route for it. **Auto-capture is on by default** for `ai.react.query`,
`ai.llm.response`, and `ai.tool.result`, so an AI agent with this plugin
stores its queries, model responses, and tool results unless you set
`auto_capture: false`.

### Keep memory in Redis

ETS memory is lost when its owner process exits. The Redis store keeps records
in Redis under a key prefix, so they survive restarts and can be shared across
nodes. Jido Memory doesn't depend on a Redis client; you pass a function that
runs one Redis command.

This example needs Redis on `localhost:6379` and the Redix client. Add
`{:redix, "~> 1.5"}` to your deps and run `mix deps.get`. The script writes
keys under `readme:memory:` and leaves them there. Save it as `redis.exs`.

```elixir
{:ok, _} = Redix.start_link("redis://localhost:6379", name: :memory_redis)
# 1.0.1 can't read stored records until this module is loaded. See the note below.
Code.ensure_loaded!(Jido.Memory.Record)

defmodule Durable.Redis do
  def command(args), do: Redix.command(:memory_redis, args)
end

defmodule Durable.Agent do
  use Jido.Agent,
    name: "durable_agent",
    default_plugins: %{
      __memory__:
        {Jido.Memory.BasicPlugin,
         %{store: {Jido.Memory.Store.Redis, [command_fn: &Durable.Redis.command/1, prefix: "readme:memory"]}}}
    }
end

alias Jido.Memory.Runtime

agent = Durable.Agent.new(id: "account-7")

case Runtime.get(agent, "contact-preference") do
  {:ok, record} -> IO.puts("Found from an earlier run: #{record.text}")
  {:error, :not_found} -> IO.puts("Nothing stored yet")
end

{:ok, _} = Runtime.remember(agent, %{id: "contact-preference", class: :semantic, kind: :preference,
  text: "Contact by email"})
```

The first run prints `Nothing stored yet`. Every later run prints
`Found from an earlier run: Contact by email`, read from Redis by a new BEAM.
Writing the same `id` again replaces the record. Remove the example's keys with
`redis-cli --scan --pattern 'readme:memory:*' | xargs redis-cli del`. The
[Basic Provider guide](https://hexdocs.pm/jido_memory/1.0.1/basic_provider.html)
covers the Redis store's options and the `:redis` provider.

> **Important:** In 1.0.1 the Redis and Postgres stores decode records with
> `:erlang.binary_to_term(binary, [:safe])`, which rejects any atom the VM
> hasn't created yet. In a fresh VM that hasn't loaded `Jido.Memory.Record`,
> `get/3` returns `{:error, :invalid_term}` with either store, and Redis
> `retrieve/3` silently returns no records. Call
> `Code.ensure_loaded!(Jido.Memory.Record)` when your
> application starts, and use `kind` atoms that your loaded code names.

## Stores, providers, and limits

Pick the store by where memory must live. The agent code and queries stay the
same.

| Store | Use it when | Your application provides |
| --- | --- | --- |
| `Jido.Memory.Store.ETS` (default) | Memory can live in one node's RAM, such as tests and single-node agents | The table's owner process |
| `Jido.Memory.Store.Redis` | Memory must survive restarts or be shared across nodes | A Redis client function as `:command_fn`, and a `:prefix` |
| `Jido.Memory.Store.Postgres` | Your application already runs an Ecto repo | `:ecto_sql` and `:postgrex` deps, the repo, and the `jido_memory_records` table, from a migration or `ensure_table?: true` |

Core also ships a `:redis` provider for calling Redis through
`Jido.Memory.Runtime` directly, and a provider contract for other memory
engines. A MemPalace provider for this API is developed in the
[jido_memory_mempalace](https://github.com/agentjido/jido_memory_mempalace)
repository and is not published on Hex.

Know the limits before you choose: the built-in provider does structured
filtering only. It has no semantic or vector search, and `text_contains` is a
substring match. Ask the runtime what the configured provider supports:

```elixir
{:ok, caps} = Jido.Memory.Runtime.capabilities(agent)
IO.inspect(caps.capabilities)
#=> [:remember, :get, :retrieve, :forget, :prune, :ingest, :explain_retrieval, :consolidate]
```

Run it with any agent from the examples above. The
[Basic Provider guide](https://hexdocs.pm/jido_memory/1.0.1/basic_provider.html)
has the Postgres migration and the `:redis` provider options, and
[Provider Contract](https://hexdocs.pm/jido_memory/1.0.1/provider_contract.html)
explains provider aliases and how to write a provider.

## Configure the plugin

`Jido.Memory.BasicPlugin` takes these options in the `:__memory__` default
plugin slot:

| Option | Default | Effect |
| --- | --- | --- |
| `store` | `{Jido.Memory.Store.ETS, [table: :jido_memory]}` | Store module and its options |
| `namespace_mode` | `:per_agent` | `:per_agent` gives `agent:<id>`; `:shared` uses `shared_namespace` |
| `shared_namespace` | `"default"` | Name of the pool in shared mode, such as `"team"` for `shared:team` |
| `namespace` | none | Fixed namespace that overrides both modes |
| `auto_capture` | `true` | Store matching Signals as records |
| `capture_signal_patterns` | `["ai.react.query", "ai.llm.response", "ai.tool.result"]` | Signal types to capture; a trailing `.*` also matches deeper types |
| `capture_rules` | `%{}` | Per-type `class`, `kind`, `text`, `source`, `tags`, `metadata`, or `skip: true` |

In an application, create the ETS tables in your application's `start/2`
before the supervision tree starts agents, so a long-lived process owns them,
and start a Jido instance as a child:

```elixir
defmodule MyApp.Jido do
  use Jido, otp_app: :my_app
end

defmodule MyApp.Application do
  use Application

  @impl true
  def start(_type, _args) do
    :ok = Jido.Memory.Store.ETS.ensure_ready(table: :support_memory)
    Supervisor.start_link([MyApp.Jido], strategy: :one_for_one, name: MyApp.Supervisor)
  end
end
```

Then start agents with `MyApp.Jido.start_agent(MyApp.SupportAgent, id: "agent-1")`.
[Using Jido.Memory](https://hexdocs.pm/jido_memory/1.0.1/using_jido_memory.html)
covers runtime options and provider selection.

## When to use something else

- If an agent only needs working state inside its own process, such as a task
  list, Jido's default `Jido.Memory.Plugin` is enough. Choose Jido Memory when
  you need to query records, share them, or keep them outside the process.
- If you need semantic or vector search, the built-in provider doesn't do it.
  Use a provider package or store that does.
- If your agents run on Jido v3, 1.0.1 can't be installed. Jido Memory 2.0 for
  Jido v3 is in development on `main`; the
  [2.0 preview guide](https://github.com/agentjido/jido_memory/blob/main/guides/jido_memory_2_preview.md)
  shows how to try it.

## Documentation

- [Using Jido.Memory](https://hexdocs.pm/jido_memory/1.0.1/using_jido_memory.html):
  the runtime, plugin, and when to use each.
- [Basic Provider](https://hexdocs.pm/jido_memory/1.0.1/basic_provider.html):
  retrieval behavior, Redis and Postgres stores, ingest, and explanations.
- [API Adapter Surface](https://hexdocs.pm/jido_memory/1.0.1/api_adapter_surface.html):
  the canonical structs, `CapabilitySet`, and `ProviderInfo`.
- [Provider Contract](https://hexdocs.pm/jido_memory/1.0.1/provider_contract.html):
  write and register your own provider.
- [`Jido.Memory.Runtime`](https://hexdocs.pm/jido_memory/1.0.1/Jido.Memory.Runtime.html):
  the memory API reference.
- [`Jido.Memory.BasicPlugin`](https://hexdocs.pm/jido_memory/1.0.1/Jido.Memory.BasicPlugin.html):
  the agent plugin reference.

## Versions and support

- **Current release:** 1.0.1, installed with `{:jido_memory, "~> 1.0"}`. Jido
  Memory follows Semantic Versioning, so 1.x releases keep this API.
- **Elixir and OTP:** requires Elixir `~> 1.18`. CI tests Elixir 1.18 on OTP 27
  and 28, 1.19 on OTP 28, and 1.20 on OTP 29.
- **Maintenance:** the 1.x line, for Jido 2.x, is maintained on the
  [`v2.x` branch](https://github.com/agentjido/jido_memory/tree/v2.x).
  It gets bug and security fixes until 2.0.0 ships, then security fixes only
  for 6 months. Jido Memory 2.0.0, for Jido v3, is in development on `main`
  and is not yet published.
- **Security:** report vulnerabilities privately as described in the
  [security policy](https://github.com/agentjido/jido_memory/blob/main/SECURITY.md),
  never in a public issue.
- **Changes:** see the
  [changelog](https://github.com/agentjido/jido_memory/blob/v1.0.1/CHANGELOG.md).

## Community and contributing

Ask questions on [Discord](https://jido.run/discord) and report bugs in
[GitHub issues](https://github.com/agentjido/jido_memory/issues). Read
[CONTRIBUTING.md](https://github.com/agentjido/jido_memory/blob/main/CONTRIBUTING.md)
before opening a pull request: 2.0 work targets `main`, and 1.x fixes target
`v2.x`.

## License

Jido Memory is released under the
[Apache License 2.0](https://github.com/agentjido/jido_memory/blob/main/LICENSE).
