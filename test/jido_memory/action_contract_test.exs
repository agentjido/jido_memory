defmodule Jido.Memory.ActionContractTest do
  use ExUnit.Case, async: true

  alias Jido.Memory.Actions.{Access, RecallForModel, RecallGranted}

  test "action contracts expose the required inputs as JSON" do
    for {action, keys} <- [
          {Access, ~w(kind name operation)},
          {RecallGranted, ~w(grant)},
          {RecallForModel, ~w(context grant)}
        ] do
      contract = action.authoring_contract()
      assert JSON.decode!(JSON.encode!(contract)) == contract
      assert Enum.sort(contract["input_schema"]["required"]) == keys
    end
  end

  test "memory identifiers must still be atoms" do
    access = %{kind: :index, name: :guides, operation: :search}
    assert {:ok, %{name: :guides, operation: :search, input: %{}}} = Access.validate_params(access)
    assert {:error, _} = Access.validate_params(%{access | name: "guides"})
    assert {:error, _} = Access.validate_params(%{access | operation: "search"})
    assert {:ok, %{grant: :history, enabled: true}} = RecallGranted.validate_params(%{grant: :history})
    assert {:error, _} = RecallGranted.validate_params(%{grant: "history"})
    assert {:error, _} = RecallGranted.validate_params(%{})
  end
end
