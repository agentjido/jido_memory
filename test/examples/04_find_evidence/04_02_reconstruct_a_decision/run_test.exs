defmodule JidoMemory.Examples.Lesson0402ReconstructADecisionTest do
  use JidoMemory.ExampleCase, async: false

  test "cites the facts that applied and were known at each date" do
    output = run_example!("04_find_evidence/04_02_reconstruct_a_decision", :mempalace)

    assert output =~ "[account-v2] Account tier: Gold. [policy-v1] Refund window: 30 days."
    assert output =~ "[account-v3] Account tier: Standard. [policy-v1] Refund window: 30 days."
  end
end
