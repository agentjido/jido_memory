defmodule JidoMemory.Examples.Lesson0203ResolveOutOfOrderEditTest do
  use JidoMemory.ExampleCase, async: false

  test "keeps the human correction over the stale proposal" do
    output = run_example!("02_review_and_commit/02_03_resolve_out_of_order_edit")

    assert output =~ "\"decision\": \"stale_proposal\""
    assert output =~ "\"decision\": \"duplicate_capture\""
    assert output =~ "Refund failed. Replacement issued."
  end
end
