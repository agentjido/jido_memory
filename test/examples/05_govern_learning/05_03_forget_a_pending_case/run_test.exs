defmodule JidoMemory.Examples.Lesson0503ForgetAPendingCaseTest do
  use JidoMemory.ExampleCase, async: false

  test "keeps the forgotten case absent after replay" do
    database = postgres_database!("memory_0503")

    output =
      run_example!("05_govern_learning/05_03_forget_a_pending_case", :arcana, [{"MEMORY_POSTGRES_URL", database}])

    assert output =~ "\"decision\": \"tombstoned\""
    assert output =~ "\"graph_entities\": 0"
    assert output =~ "No retained case evidence."
  end
end
