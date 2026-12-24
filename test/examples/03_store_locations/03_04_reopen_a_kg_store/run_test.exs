defmodule JidoMemory.Examples.Lesson0304ReopenAKgStoreTest do
  use JidoMemory.ExampleCase, async: false

  test "keeps each named graph after reopen and denies the private scope" do
    output = run_example!("03_store_locations/03_04_reopen_a_kg_store", :kg)

    assert output =~ "\"reopened\": true"
    assert output =~ "[refund-guide] Alice prefers a callback before any refund."
    assert output =~ "[refund-guide] The project uses the standard refund form."
    assert output =~ "\"decision\": \"deny\""
    assert output =~ "No approved evidence."
  end
end
