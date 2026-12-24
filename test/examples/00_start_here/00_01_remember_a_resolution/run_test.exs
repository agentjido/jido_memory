defmodule JidoMemory.Examples.Lesson0001RememberAResolutionTest do
  use JidoMemory.ExampleCase, async: false

  test "recalls the stored resolution with its source Signal" do
    output = run_example!("00_start_here/00_01_remember_a_resolution")

    assert output =~ "Recalled resolution"
    assert output =~ "key: \"T-17\""
    assert output =~ "Refunded the second charge"
    assert output =~ "source_signal_id:"
  end
end
