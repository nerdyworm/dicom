defmodule Dicom.AbstractSyntax do
  def decode(<<48, _, length::size(16), data::binary>>) do
    nb_bytes = byte_size(data)
    string = :binary.part(data, 0, length)
    rest = :binary.part(data, length, nb_bytes - length)
    {:ok, string, rest}
  end
end
