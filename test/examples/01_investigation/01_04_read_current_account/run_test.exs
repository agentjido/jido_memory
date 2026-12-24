defmodule JidoMemory.Examples.Lesson0104ReadCurrentAccountTest do
  use JidoMemory.ExampleCase, async: false

  test "reads the current tenant's account through AshJido" do
    output = run_example!("01_investigation/01_04_read_current_account", :ash, [{"MEMORY_ARCANA", "1"}])

    assert output =~ "\"account_key\": \"AC-17\""
    assert output =~ "\"tenant\": \"north\""
    assert output =~ "\"tenant\": \"south\""
    assert output =~ "\"decision\": \"allowed\""
  end
end
