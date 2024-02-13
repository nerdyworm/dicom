defmodule Dicom.CEchoScp do
  def encode({:implicit, :little}, uid, rqid) do
    info = %{
      {0x0000, 0x0002, "UI"} => uid,
      {0x0000, 0x0100, "US"} => 0x8030,
      {0x0000, 0x0120, "US"} => rqid,
      {0x0000, 0x0800, "US"} => 0x0101,
      {0x0000, 0x0900, "US"} => 0x0000
    }

    data = Dicom.DataElements.encode(info)
    header = Dicom.DataElements.encode(0, 0, "UL", byte_size(data))
    <<header::binary, data::binary>>
  end
end
