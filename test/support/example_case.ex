defmodule JidoMemory.ExampleCase do
  @moduledoc """
  Runs a numbered example script as its README documents and returns its output.

  Each `run.exs` checks its own trace and answer and exits nonzero on a
  mismatch. Root examples run from the package root. Integration examples run
  from their project under `examples/integrations/`, which needs its
  dependencies, optional checkouts, and sometimes PostgreSQL.

  The tests carry the `:example` tag. Run them with `mix test --include example`.
  """

  use ExUnit.CaseTemplate

  @root Path.expand("../..", __DIR__)

  using do
    quote do
      import JidoMemory.ExampleCase

      @moduletag :example
      @moduletag timeout: 600_000
    end
  end

  @typedoc "Where an example runs: the package root or an integration project."
  @type project :: :root | :ash | :arcana | :ecto | :kg | :mempalace

  @doc """
  Runs `examples/<lesson>/run.exs` in `project` and returns its output.

  Fails the test with the output when the script exits nonzero. Pass extra
  environment variables in `env`.
  """
  @spec run_example!(String.t(), project(), [{String.t(), String.t()}]) :: String.t()
  def run_example!(lesson, project \\ :root, env \\ []) do
    script = Path.join([@root, "examples", lesson, "run.exs"])
    assert File.regular?(script), "missing example script #{script}"

    {dir, script} =
      case project do
        :root -> {@root, Path.relative_to(script, @root)}
        name -> {Path.join([@root, "examples/integrations", to_string(name)]), "../../#{lesson}/run.exs"}
      end

    env = [{"MIX_ENV", "dev"} | env]
    {output, status} = System.cmd("mix", ["run", script], cd: dir, env: env, stderr_to_stdout: true)

    assert status == 0, """
    #{lesson} exited with status #{status} in #{Path.relative_to(dir, @root)}.

    #{output}
    """

    output
  end

  @doc """
  Creates an empty PostgreSQL database with the `vector` extension.

  Reads the server from `MEMORY_POSTGRES_URL` and returns the URL of the new
  database. Drops the database when the test exits.
  """
  @spec postgres_database!(String.t()) :: String.t()
  def postgres_database!(prefix) do
    url = fetch_env!("MEMORY_POSTGRES_URL", "a PostgreSQL server with the pgvector extension")
    name = "#{prefix}_#{System.unique_integer([:positive])}"
    psql!(url, "CREATE DATABASE #{name}")
    database = url |> URI.parse() |> Map.put(:path, "/" <> name) |> URI.to_string()
    psql!(database, "CREATE EXTENSION vector")
    ExUnit.Callbacks.on_exit(fn -> psql!(url, "DROP DATABASE IF EXISTS #{name} WITH (FORCE)") end)
    database
  end

  defp psql!(url, sql) do
    {output, status} = System.cmd("psql", [url, "-v", "ON_ERROR_STOP=1", "-qc", sql], stderr_to_stdout: true)
    assert status == 0, "psql failed: #{sql}\n#{output}"
  end

  defp fetch_env!(name, description) do
    case System.get_env(name) do
      value when is_binary(value) and value != "" -> value
      _ -> flunk("Set #{name} to #{description}. See examples/README.md.")
    end
  end
end
