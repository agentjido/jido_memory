defmodule JidoMemory.Examples.Lesson0301CompareAgentStateAndEtsTest do
  use JidoMemory.ExampleCase, async: false

  test "recalls the same resolution from both stores" do
    output = run_example!("03_store_locations/03_01_compare_agent_state_and_ets")

    assert output =~ "\"grant\": \"prior_resolutions\""
    assert output =~ "\"answer\": \"[T-17] Refunded the second charge\""
    assert output =~ "\"answer\": \"I don't have a prior resolution in memory.\""
  end
end
