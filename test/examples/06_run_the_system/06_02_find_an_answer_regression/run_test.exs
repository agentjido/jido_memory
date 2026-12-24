defmodule JidoMemory.Examples.Lesson0602FindAnAnswerRegressionTest do
  use JidoMemory.ExampleCase, async: false

  test "finds the repair only with the graph and approved procedure" do
    database = postgres_database!("memory_0602")

    output =
      run_example!("06_run_the_system/06_02_find_an_answer_regression", :arcana, [{"MEMORY_POSTGRES_URL", database}])

    assert output =~ "\"mode\": \"off\""
    assert output =~ "\"mode\": \"hybrid\""
    assert output =~ "Check the queue, then select Prime [G-REPAIR] [PROC-4]."
  end
end
