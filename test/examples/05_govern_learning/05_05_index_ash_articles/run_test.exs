defmodule JidoMemory.Examples.Lesson0505IndexAshArticlesTest do
  use JidoMemory.ExampleCase, async: false

  test "keeps withdrawn and revoked articles out of the model input" do
    database = postgres_database!("memory_0505")

    output =
      run_example!("05_govern_learning/05_05_index_ash_articles", :ash, [
        {"MEMORY_POSTGRES_URL", database},
        {"MEMORY_ARCANA", "1"}
      ])

    assert output =~ "\"decision\": \"withdrawn\""
    assert output =~ "\"decision\": \"denied\""
    assert output =~ "\"key\": \"HELP-17\""
    assert output =~ "No approved knowledge article."
  end
end
