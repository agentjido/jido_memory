defmodule JidoMemory.Examples.Lesson0504RepairAnIndexJobTest do
  use JidoMemory.ExampleCase, async: false

  test "retries the failed job and skips indexed guides" do
    database = postgres_database!("memory_0504")
    output = run_example!("05_govern_learning/05_04_repair_an_index_job", :arcana, [{"MEMORY_POSTGRES_URL", database}])

    assert output =~ "\"decision\": \"already_indexed\""
    assert output =~ "\"status\": \"indexed\""
    assert output =~ "guides/restore.md"
  end
end
