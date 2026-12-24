defmodule JidoMemory.Examples.Lesson0404RankEvidenceTest do
  use JidoMemory.ExampleCase, async: false

  test "ranks evidence from several search paths" do
    database = postgres_database!("memory_0404")
    output = run_example!("04_find_evidence/04_04_rank_evidence", :arcana, [{"MEMORY_POSTGRES_URL", database}])

    assert output =~ "\"ranking\": {"
    assert output =~ "\"time\": ["
    assert output =~ "guides/supported-policy.md"
    assert output =~ "guides/retired-policy.md"
  end
end
