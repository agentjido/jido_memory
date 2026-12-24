defmodule JidoMemory.Examples.Lesson0403AnswerForAnExactReleaseTest do
  use JidoMemory.ExampleCase, async: false

  test "cites each indexed release and reports a gap" do
    database = postgres_database!("memory_0403")

    output =
      run_example!("04_find_evidence/04_03_answer_for_an_exact_release", :arcana, [{"MEMORY_POSTGRES_URL", database}])

    assert output =~ "\"version\": \"v1.0.0\""
    assert output =~ "\"version\": \"v2.0.0\""
    assert output =~ "No indexed guide for support_kit@v3.0.0."
  end
end
