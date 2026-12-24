defmodule JidoMemory.Examples.Lesson0303RejectAStaleAdapterResultTest do
  use JidoMemory.ExampleCase, async: false

  test "keeps the stale revision out of the model input" do
    output = run_example!("03_store_locations/03_03_reject_a_stale_adapter_result")

    assert output =~ "\"decision\": \"stale_revision\""
    assert output =~ "\"answer\": \"[T-17] Replacement issued after the refund failed.\""
  end
end
