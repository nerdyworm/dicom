defmodule Dicom.Lua do
  def init(context) do
    preamble = """
    local medkit = { };
    """

    vm = :luerl.init()
    {_, vm} = :luerl.do(preamble, vm)
    vm
  end

  def stdlib(vm, context) do
    vm
    |> Luerl.set_table([:dbg], fn a, state ->
      # Cat.broadcast(channel, {:lua, :print, a})
      {[], state}
    end)
    |> Luerl.set_table([:print], fn a, state ->
      # Cat.broadcast(channel, {:lua, :print, a})
      {[], state}
    end)
    |> Luerl.set_table([:jitter], fn _, state ->
      :timer.sleep(:rand.uniform(1000) + 500)
      {[], state}
    end)
  end

  def run(script, args, channel) when is_binary(script) do
    try do
      run(init(channel), script, args)
    rescue
      error ->
        case error do
          %{original: {:lua_error, name, vm}} ->
            stacktrace = :luerl.get_stacktrace(vm)
            {:error, inspect(name) <> " " <> inspect(stacktrace)}

          error ->
            IO.inspect(error)
            IO.puts(Exception.format(:error, error, __STACKTRACE__))
            {:error, "Your script is broken in a wild way..."}
        end
    end
  end

  def run(vm, script, args) when is_binary(script) do
    # max_reductions = :infinity
    # flags = [priority: :low]
    # timeout = 10_000

    try do
      # case :luerl.do(script, vm, max_reductions, flags, timeout) do
      case :luerl.do(script, vm) do
        {:error, {:lua_error, name, vm}} ->
          stacktrace = :luerl.get_stacktrace(vm)
          {:error, inspect(name) <> " stack=" <> inspect(stacktrace)}

        {:error, {:badmatch, {:error, error, []}}} ->
          case error do
            [{line, :luerl_parse, errors}] ->
              things = Enum.map(errors, &to_string/1) |> Enum.join(" ")
              {:error, "ParseError line=#{line} message=#{things}"}

            error ->
              {:error, inspect(error, label: "not handled")}
          end

        {:error, error} ->
          {:error, inspect(error, label: "last case")}

        {[], vm} ->
          case :luerl.call_function([:run], args, vm) do
            {[], _vm} ->
              {:ok, nil}

            {[result | _], _vm} ->
              {:ok, decode(result)}
          end
      end
    catch
      error ->
        {:error, inspect(error)}
    end
  end

  def decode([{key, value} | rest]) when is_binary(key) do
    acc = %{key => decode(value)}

    Enum.reduce(rest, acc, fn value, acc ->
      map = decode(value)
      Map.merge(acc, map)
    end)
  end

  def decode(results) when is_list(results) do
    Enum.map(results, &decode/1)
  end

  def decode({key, value}) when is_binary(key) do
    %{key => decode(value)}
  end

  def decode({key, value}) when is_number(key) do
    decode(value)
  end

  def decode(value) do
    value
  end
end
