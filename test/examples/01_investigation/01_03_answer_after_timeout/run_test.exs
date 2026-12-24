defmodule JidoMemory.Examples.Lesson0103AnswerAfterTimeoutTest do
  use JidoMemory.ExampleCase, async: false

  test "reports history and defers without current policy" do
    output = run_example!("01_investigation/01_03_answer_after_timeout")

    assert output =~ "\"status\": \"timeout\""
    assert output =~ "\"status\": \"deferred\""
    assert output =~ "\"reason\": \"policy_unavailable\""
  end
end
