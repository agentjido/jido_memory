defmodule Jido.Memory.Helpers do
  @moduledoc false

  @spec map_get(map(), atom(), term()) :: term()
  def map_get(map, key, default \\ nil)

  def map_get(%{} = map, key, default) do
    Map.get(map, key, Map.get(map, Atom.to_string(key), default))
  end

  def map_get(_value, _key, default), do: default

  @spec pick_value(keyword(), map(), atom(), term()) :: term()
  def pick_value(opts, attrs, key, default \\ nil) when is_list(opts) and is_map(attrs) do
    case Keyword.fetch(opts, key) do
      {:ok, value} -> value
      :error -> map_get(attrs, key, default)
    end
  end

  @spec plugin_state(map() | struct(), atom()) :: map()
  def plugin_state(%{state: %{} = state}, key), do: plugin_state(state, key)

  def plugin_state(%{} = map, key) do
    case Map.get(map, key) do
      %{} = plugin_state -> plugin_state
      _ -> %{}
    end
  end

  def plugin_state(_target, _key), do: %{}

  @spec target_id(map() | struct()) :: String.t() | nil
  def target_id(%{id: id}) when is_binary(id), do: id
  def target_id(%{agent: %{id: id}}) when is_binary(id), do: id
  def target_id(_target), do: nil

  @spec normalize_map(term()) :: map()
  def normalize_map(%{} = map), do: map
  def normalize_map(_value), do: %{}

  @spec normalize_optional_string(term()) :: String.t() | nil
  def normalize_optional_string(value) when is_binary(value) do
    trimmed = String.trim(value)
    if trimmed == "", do: nil, else: trimmed
  end

  def normalize_optional_string(_value), do: nil

  @spec put_opt_if_missing(keyword(), atom(), term()) :: keyword()
  def put_opt_if_missing(opts, _key, nil), do: opts

  def put_opt_if_missing(opts, key, value) when is_list(opts) do
    case Keyword.get(opts, key) do
      nil -> Keyword.put(opts, key, value)
      _ -> opts
    end
  end

  # A stored record can name atoms, such as an open `kind`, that a freshly
  # started VM has not created yet, and `[:safe]` decoding rejects those. The
  # VM that wrote the term already had them, so create the ones the term names,
  # up to a fixed limit, and decode again with `[:safe]`.
  @max_new_atoms 256

  @spec decode_stored_term(binary()) :: {:ok, term()} | {:error, :invalid_term}
  def decode_stored_term(binary) when is_binary(binary) do
    {:ok, :erlang.binary_to_term(binary, [:safe])}
  rescue
    ArgumentError -> decode_with_missing_atoms(binary)
  end

  defp decode_with_missing_atoms(<<131, rest::binary>> = binary) do
    with {:ok, atoms, <<>>} <- term_atoms(rest, 1, []),
         missing = atoms |> Enum.uniq() |> Enum.reject(&existing_atom?/1),
         true <- length(missing) <= @max_new_atoms do
      Enum.each(missing, fn {name, encoding} -> :erlang.binary_to_atom(name, encoding) end)
      {:ok, :erlang.binary_to_term(binary, [:safe])}
    else
      _ -> {:error, :invalid_term}
    end
  rescue
    ArgumentError -> {:error, :invalid_term}
  end

  defp decode_with_missing_atoms(_binary), do: {:error, :invalid_term}

  defp existing_atom?({name, encoding}) do
    _ = :erlang.binary_to_existing_atom(name, encoding)
    true
  rescue
    ArgumentError -> false
  end

  # Walks the external term format and collects atom names without creating
  # them. Terms that `[:safe]` decoding should not accept, such as pids,
  # references and funs, stop the walk.
  defp term_atoms(rest, 0, acc), do: {:ok, acc, rest}

  defp term_atoms(<<119, len, name::binary-size(len), rest::binary>>, n, acc),
    do: term_atoms(rest, n - 1, [{name, :utf8} | acc])

  defp term_atoms(<<118, len::16, name::binary-size(len), rest::binary>>, n, acc),
    do: term_atoms(rest, n - 1, [{name, :utf8} | acc])

  defp term_atoms(<<115, len, name::binary-size(len), rest::binary>>, n, acc),
    do: term_atoms(rest, n - 1, [{name, :latin1} | acc])

  defp term_atoms(<<100, len::16, name::binary-size(len), rest::binary>>, n, acc),
    do: term_atoms(rest, n - 1, [{name, :latin1} | acc])

  defp term_atoms(<<97, _, rest::binary>>, n, acc), do: term_atoms(rest, n - 1, acc)
  defp term_atoms(<<98, _::32, rest::binary>>, n, acc), do: term_atoms(rest, n - 1, acc)
  defp term_atoms(<<70, _::64, rest::binary>>, n, acc), do: term_atoms(rest, n - 1, acc)
  defp term_atoms(<<106, rest::binary>>, n, acc), do: term_atoms(rest, n - 1, acc)
  defp term_atoms(<<107, len::16, _::binary-size(len), rest::binary>>, n, acc), do: term_atoms(rest, n - 1, acc)
  defp term_atoms(<<109, len::32, _::binary-size(len), rest::binary>>, n, acc), do: term_atoms(rest, n - 1, acc)
  defp term_atoms(<<77, len::32, _, _::binary-size(len), rest::binary>>, n, acc), do: term_atoms(rest, n - 1, acc)
  defp term_atoms(<<110, len, _, _::binary-size(len), rest::binary>>, n, acc), do: term_atoms(rest, n - 1, acc)
  defp term_atoms(<<111, len::32, _, _::binary-size(len), rest::binary>>, n, acc), do: term_atoms(rest, n - 1, acc)
  defp term_atoms(<<104, arity, rest::binary>>, n, acc), do: term_atoms(rest, n - 1 + arity, acc)
  defp term_atoms(<<105, arity::32, rest::binary>>, n, acc), do: term_atoms(rest, n - 1 + arity, acc)
  defp term_atoms(<<116, pairs::32, rest::binary>>, n, acc), do: term_atoms(rest, n - 1 + 2 * pairs, acc)
  # A list holds its elements and then its tail.
  defp term_atoms(<<108, len::32, rest::binary>>, n, acc), do: term_atoms(rest, n + len, acc)
  defp term_atoms(_binary, _n, _acc), do: :error
end
