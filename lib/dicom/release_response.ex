defmodule Dicom.ReleaseResponse do
  def encode(r) do
    <<0x6, 0, 4::32, r::32-bitstring>>
  end
end
