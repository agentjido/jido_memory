defmodule JidoMemory.Examples.Lesson0401ResumeWithMempalaceTest do
  use JidoMemory.ExampleCase, async: false

  test "opens the supporting passages and holds the unconfirmed change" do
    output = run_example!("04_find_evidence/04_01_resume_with_mempalace", :mempalace)

    assert output =~ "\"decision\": \"opened\""
    assert output =~ "\"decision\": \"withheld\""
    assert output =~ "\"action\": \"ask_for_confirmation\""
    assert output =~ "T-17.txt#exchange-1"
  end
end
