defmodule JidoMemory.Examples.Lesson0501ApproveAProcedureTest do
  use JidoMemory.ExampleCase, async: false

  test "replays known cases against the candidate procedure" do
    output = run_example!("05_govern_learning/05_01_approve_a_procedure")

    assert output =~ "\"case_id\": \"T-10\""
    assert output =~ "\"expected\": \"ask_for_policy\""
    assert output =~ "\"actual\": \"decline\""
  end
end
