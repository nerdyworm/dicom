defmodule Dicom.ReleaseRequest do
  def decode(<<0x05, _, 4::32, r::32-bitstring, rest::binary>>) do
    {:ok, r, rest}
  end
end
