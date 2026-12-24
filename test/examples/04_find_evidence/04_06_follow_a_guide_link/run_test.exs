defmodule JidoMemory.Examples.Lesson0406FollowAGuideLinkTest do
  use JidoMemory.ExampleCase, async: false

  test "follows the graph link from the symptom to the repair" do
    database = postgres_database!("memory_0406")
    output = run_example!("04_find_evidence/04_06_follow_a_guide_link", :arcana, [{"MEMORY_POSTGRES_URL", database}])

    assert output =~ "\"graph\": {"
    assert output =~ "\"hybrid\": {"
    assert output =~ "[v1.0/guides/symptoms.md] S17 refund charge alert means a stalled settlement relay."
    assert output =~ "[v1.0/guides/repair.md]"
  end
end
