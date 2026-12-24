defmodule JidoMemory.Examples.Lesson0601ResolveAcrossAgentsTest do
  use JidoMemory.ExampleCase, async: false

  test "carries the approved receipt into the next case" do
    output = run_example!("06_run_the_system/06_01_resolve_across_agents")

    assert output =~ "\"session_id\": \"shift-one\""
    assert output =~ "\"session_id\": \"shift-two\""
    assert output =~ "sent receipt R-18"
  end
end
