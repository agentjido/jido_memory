defmodule JidoMemory.Examples.Lesson0003FitAndCheckEvidenceTest do
  use JidoMemory.ExampleCase, async: false

  test "bounds the evidence and revises from the verified excerpt" do
    output = run_example!("00_start_here/00_03_fit_and_check_evidence")

    assert output =~ "\"reason\": \"evidence_budget\""
    assert output =~ "\"budget_bytes\": 40"
    assert output =~ "\"decision\": \"accepted_revision\""
  end
end
