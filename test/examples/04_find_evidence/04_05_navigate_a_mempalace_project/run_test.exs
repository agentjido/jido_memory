defmodule JidoMemory.Examples.Lesson0405NavigateAMempalaceProjectTest do
  use JidoMemory.ExampleCase, async: false

  test "narrows the search to the billing room" do
    output = run_example!("04_find_evidence/04_05_navigate_a_mempalace_project", :mempalace)

    assert output =~ "\"room\": \"billing\""
    assert output =~ "\"path\": \"billing/callback.md\""
    assert output =~ "\"wing\": \"support\""
  end
end
