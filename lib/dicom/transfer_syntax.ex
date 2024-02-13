defmodule Dicom.TransferSyntax do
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
