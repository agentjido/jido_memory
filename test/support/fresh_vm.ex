defmodule JidoMemory.Test.FreshVM do
  @moduledoc false

  # A test VM already has every atom its code names, so it can't show how a
  # store reads records written by another VM. Renaming an atom inside stored
  # binaries to a same-length name this VM has never created reproduces what a
  # freshly started VM sees, for example for an open `kind` value.

  @spec forget_atom(binary(), atom(), String.t()) :: binary()
  def forget_atom(binary, atom, new_name) when is_binary(binary) do
    :binary.replace(binary, Atom.to_string(atom), new_name, [:global])
  end

  @spec unused_name_like(atom()) :: String.t()
  def unused_name_like(atom) do
    size = byte_size(Atom.to_string(atom))
    name = "u" <> (:crypto.strong_rand_bytes(size) |> Base.encode16(case: :lower) |> binary_part(0, size - 1))

    try do
      _ = String.to_existing_atom(name)
      unused_name_like(atom)
    rescue
      ArgumentError -> name
    end
  end
end
