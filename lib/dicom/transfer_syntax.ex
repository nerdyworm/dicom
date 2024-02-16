defmodule Dicom.TransferSyntax do
  @implicit_little_endian "1.2.840.10008.1.2"
  @explicit_little_endian "1.2.840.10008.1.2.1"
  @explicit_big_endian "1.2.840.10008.1.2.2"

  def implicit_little_endian, do: @implicit_little_endian
  def explicit_little_endian, do: @explicit_little_endian
  def explicit_big_endian, do: @explicit_big_endian

  def to_strategy(@explicit_little_endian), do: {:explicit, :little}
  def to_strategy(@implicit_little_endian), do: {:implicit, :little}
  def to_strategy(@explicit_big_endian), do: {:explicit, :big}

  def decode_list(data) do
    decode_list(decode(data), [], <<>>)
  end

  def decode_list(:error, acc, rest) do
    {:ok, Enum.reverse(acc), rest}
  end

  def decode_list({:ok, str, rest}, acc, _) do
    decode_list(decode(rest), [str | acc], rest)
  end

  def decode(<<64, 0, length::size(16), data::binary>>) do
    total = byte_size(data)
    transfer_syntax = :binary.part(data, 0, length)
    rest = :binary.part(data, length, total - length)
    {:ok, transfer_syntax, rest}
  end

  def decode(_data) do
    :error
  end
end
