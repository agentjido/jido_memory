defmodule JidoMemory.Examples.Lesson0002AnswerFromMemoryTest do
  use JidoMemory.ExampleCase, async: false

  test "answers from recall and declines without it" do
    output = run_example!("00_start_here/00_02_answer_from_memory")

    assert output =~ "\"answer\": \"[T-17] Refunded the second charge\""
    assert output =~ "\"answer\": \"I don't have a prior resolution in memory.\""
    assert output =~ "\"decision\": \"disabled\""
  end
end
