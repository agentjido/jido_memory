defmodule JidoMemory.Examples.Lesson0407DiagnoseAcrossGraphsTest do
  use JidoMemory.ExampleCase, async: false

  test "selects the repair tested for the account's device" do
    output = run_example!("04_find_evidence/04_07_diagnose_across_graphs", :kg)

    assert output =~ "\"reason\": \"matched_account_device_id\""
    assert output =~ "\"rejected\": \"https://example.test/memory/product/relay-d1\""
    assert output =~ "\"tested_version\": \"v2\""
    assert output =~ "\"decision\": \"wrong_version\""
    assert output =~ "\"decision\": \"denied\""
  end
end
