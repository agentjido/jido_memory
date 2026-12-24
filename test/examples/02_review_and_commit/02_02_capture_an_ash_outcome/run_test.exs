defmodule JidoMemory.Examples.Lesson0202CaptureAnAshOutcomeTest do
  use JidoMemory.ExampleCase, async: false

  test "captures the confirmed outcome once with its revision" do
    output = run_example!("02_review_and_commit/02_02_capture_an_ash_outcome", :ash, [{"MEMORY_ARCANA", "1"}])

    assert output =~ "\"decision\": \"captured\""
    assert output =~ "\"amount_cents\": 2450"
    assert output =~ "\"revision\": 2"
  end
end
