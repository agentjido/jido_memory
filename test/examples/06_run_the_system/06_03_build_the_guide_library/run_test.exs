defmodule JidoMemory.Examples.Lesson0603BuildTheGuideLibraryTest do
  use JidoMemory.ExampleCase, async: false

  test "imports the fixture releases and flags gaps" do
    database = postgres_database!("memory_0603")

    output =
      run_example!("06_run_the_system/06_03_build_the_guide_library", :arcana, [{"MEMORY_POSTGRES_URL", database}])

    assert output =~ "\"package\": \"library_fixture\""
    assert output =~ "\"status\": \"no_guides\""
    assert output =~ "\"status\": \"repair_required\""
  end
end
