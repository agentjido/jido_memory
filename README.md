# Jido.Memory

[![Hex.pm](https://img.shields.io/hexpm/v/jido_memory.svg)](https://hex.pm/packages/jido_memory)
[![Hex Docs](https://img.shields.io/badge/hex-docs-lightgreen.svg)](https://hexdocs.pm/jido_memory/)
[![CI](https://github.com/agentjido/jido_memory/actions/workflows/ci.yml/badge.svg?branch=release%2Fv3)](https://github.com/agentjido/jido_memory/actions/workflows/ci.yml)
[![License](https://img.shields.io/hexpm/l/jido_memory.svg)](https://github.com/agentjido/jido_memory/blob/main/LICENSE)
[![Website](https://img.shields.io/badge/website-jido.run-0f172a.svg)](https://jido.run)
[![Ecosystem](https://img.shields.io/badge/ecosystem-jido.run-0ea5e9.svg)](https://jido.run/ecosystem)
[![Discord](https://img.shields.io/badge/discord-join-5865F2.svg?logo=discord&logoColor=white)](https://jido.run/discord)

`Jido.Memory` is the memory integration package for `Jido.Agent`.

This branch develops Jido Memory **2.0.0** for Jido v3. The
[upgrade guide](guides/upgrading_to_2.md) lists the API changes and legacy
provider pins.

## Installation

Hex has only the 1.x releases. Until 2.0.0 is published, add this branch
and the Jido v3 release it supports to `deps/0` in `mix.exs`.

```elixir
{:jido, "== 3.0.0-beta.3"},
{:jido_memory, github: "agentjido/jido_memory", branch: "release/v3"}
```

## Jido v3 examples

Run the model example. It asks the same question with recall enabled and
then disabled, using an offline model fixture that needs no credentials.
Its [README](examples/00_start_here/00_02_answer_from_memory/README.md)
shows how to pass `--config` for a live ReqLLM model.

```sh
mix example.memory
```

See the [examples ladder](docs/examples-ladder.md) for the 29 ladder cases,
backend setup, and verification results. The separate
[starter example](examples/00_start_here/00_01_remember_a_resolution/README.md)
shows how to store a resolution.

## Remember a record from an Action

Return `Memory.remember/3` or `Memory.forget/2` from an Action as a Directive.
The Turn validates the value against the collection schema and applies it
with the rest of the Agent state.

```elixir
defmodule SupportDesk do
  use Jido.Agent, name: "support_desk", plugins: [Jido.Memory.Plugin]

  alias Jido.{Joi, Memory}

  memory do
    collection :resolutions, max_entries: 3 do
      schema Joi.object(%{issue: Joi.string(), summary: Joi.string()})
    end
  end

  routes do
    signal_source("/support/tickets")

    route "support.ticket.resolved", as: :resolve do
      action %{key: key, value: value},
        schema: Joi.object(%{key: Joi.string(), value: Joi.map()}),
        context: context do
        {:ok, context.agent_state, [Memory.remember(:resolutions, key, value)]}
      end
    end
  end
end

desk = SupportDesk.instantiate!(id: "desk")
value = %{issue: "duplicate_charge", summary: "Refunded the second charge"}
{:ok, desk, _directives} = SupportDesk.cmd(desk, SupportDesk.resolve_signal!(%{key: "T-17", value: value}))
{:ok, [%{key: "T-17", value: ^value}]} = Jido.Memory.recall(desk, :resolutions, where: %{issue: "duplicate_charge"})
```

The [Agent fixture](test/support/fixtures/agent_state.exs) also shows the
forget route and a bounded collection.

Use the Agent's `memory` block to declare collections, model read grants,
and read-only external collections. Use native Flow steps to call Actions
that fetch or index evidence. See the
[exact-release guide example](examples/04_find_evidence/04_03_answer_for_an_exact_release/README.md)
for an Agent that fetches a Git document, indexes it in Arcana, and uses it
as evidence on a later Turn.

## Write a record and read the latest value

Set `put: true` on a state collection to accept the `jido.memory.put`
Signal. This lets a caller who can send Signals write that collection.
Use the option only for trusted writers. Leave it off to keep writes
behind your own domain Actions and `Memory.remember/3` directives.

```elixir
defmodule Juror do
  use Jido.Agent, name: "juror", plugins: [Jido.Memory.Plugin]

  memory do
    collection :beliefs, max_entries: 6, put: true do
      schema Jido.Joi.object(%{note: Jido.Joi.string()})
    end
  end
end

alias Jido.Memory
juror = Juror.instantiate!(id: "lee")
:empty = Memory.latest(juror, :beliefs)
{:ok, next} = Memory.put(juror, :beliefs, "1", %{note: "Need another source"})
{:ok, %{note: "Need another source"}} = Memory.latest(next, :beliefs)
{:error, {:unknown_collection, :other}} = Memory.latest(next, :other)
```

`Memory.put/4` runs a local Agent Turn and returns the updated Agent. Keep
it for later reads. `Memory.latest/2` and `Memory.recall/3` only read. A
repeat write to the same key replaces that record and moves it to the front.
Use `Memory.recall/3` for the key, value and source Signal ID.

For an AgentServer, send the write Signal to the running instance.
The server validates and commits the change. Check the Turn status
before reading the committed snapshot.

```elixir
{:ok, _runtime} = Jido.start_link(name: MyApp.Jido)
{:ok, server} = Jido.start_agent(MyApp.Jido, juror)
:ok = Jido.AgentServer.await_ready(server)

{:ok, signal} = Memory.put_signal(:beliefs, "2", %{note: "Source confirmed"})
{:ok, %{status: :committed}} = Jido.AgentServer.call(server, signal)
{:ok, %{note: "Source confirmed"}} = Memory.latest(Jido.AgentServer.snapshot(server).agent, :beliefs)
```

See the [Agent and server tests](test/jido_memory/access_test.exs) for
replacement, failed writes and isolation. External collections stay read-only.

## Jido v2 reference

Use the [previous source and docs](https://github.com/agentjido/jido_memory/tree/09e2ddbf0a35ec54349b5c5d4f36ca369ceaa7d7) for the
Jido Memory 1.x provider API.
