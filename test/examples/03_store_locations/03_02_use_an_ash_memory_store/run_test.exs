defmodule JidoMemory.Examples.Lesson0302UseAnAshMemoryStoreTest do
  use JidoMemory.ExampleCase, async: false

  test "applies Ash tenant and access policy to recall and commit" do
    output = run_example!("03_store_locations/03_02_use_an_ash_memory_store", :ash, [{"MEMORY_ARCANA", "1"}])

    assert output =~ "\"decision\": \"forbidden\""
    assert output =~ "\"answer\": \"[T-17] Refunded the second charge\""
    assert output =~ "\"tenant\": \"north\""
  end
end
