defmodule JidoMemory.Examples.Lesson0102DenyALookupTest do
  use JidoMemory.ExampleCase, async: false

  test "denies the other customer's record and continues" do
    output = run_example!("01_investigation/01_02_deny_a_lookup")

    assert output =~ "\"status\": \"denied\""
    assert output =~ "\"reason\": \"scope_mismatch\""
    assert output =~ "\"text\": \"[T-17] Refunded the second charge\""
  end
end
