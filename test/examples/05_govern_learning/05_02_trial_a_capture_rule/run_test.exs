defmodule JidoMemory.Examples.Lesson0502TrialACaptureRuleTest do
  use JidoMemory.ExampleCase, async: false

  test "shows the shadow rule's extra evidence" do
    output = run_example!("05_govern_learning/05_02_trial_a_capture_rule")

    assert output =~ "\"verified_reason\": \"duplicate settlement\""
    assert output =~ "\"key\": \"T-18\""
  end
end
