defmodule JidoMemory.Examples.Lesson0204RecoverALostAcknowledgementTest do
  use JidoMemory.ExampleCase, async: false

  test "recovers one record and receipt on SQLite" do
    output = run_example!("02_review_and_commit/02_04_recover_a_lost_acknowledgement", :ecto)

    assert output =~ "\"records\": 1"
    assert output =~ "\"receipts\": 1"
    assert output =~ "Refunded the second charge."
  end

  test "recovers one record and receipt on PostgreSQL" do
    database = postgres_database!("memory_0204")

    output =
      run_example!("02_review_and_commit/02_04_recover_a_lost_acknowledgement", :ecto, [
        {"MEMORY_POSTGRES_URL", database},
        {"MEMORY_ECTO_DRIVER", "postgres"}
      ])

    assert output =~ "\"records\": 1"
    assert output =~ "\"receipts\": 1"
    assert output =~ "Refunded the second charge."
  end
end
