defmodule JidoMemory.Examples.Lesson0101InvestigateAChargeTest do
  use JidoMemory.ExampleCase, async: false

  test "refines the lookup until one resolution matches" do
    output = run_example!("01_investigation/01_01_investigate_a_charge")

    assert output =~ "\"stop\": \"one_match\""
    assert output =~ "\"charge\": \"posted\""
    assert output =~ "\"key\": \"T-17\""
  end
end
