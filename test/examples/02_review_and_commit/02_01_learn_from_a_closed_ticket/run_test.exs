defmodule JidoMemory.Examples.Lesson0201LearnFromAClosedTicketTest do
  use JidoMemory.ExampleCase, async: false

  test "approves the resolution and holds the preference" do
    output = run_example!("02_review_and_commit/02_01_learn_from_a_closed_ticket")

    assert output =~ "\"resolution\": \"approved\""
    assert output =~ "\"preference\": \"awaiting_confirmation\""
    assert output =~ "\"refund_id\": \"R-17\""
  end
end
