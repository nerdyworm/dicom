defmodule DicomDataElementsTest do
  use ExUnit.Case

  test "encoding a map of elements" do
    # don't relaly like this
    info = %{
      {0x0000, 0x0002, "UI"} => "1.2.3.4.5",
      {0x0000, 0x0100, "US"} => 0x8001,
      {0x0000, 0x0120, "US"} => 1,
      {0x0000, 0x0800, "US"} => 0x0101,
      {0x0000, 0x0900, "US"} => 0x0000,
      {0x0000, 0x1000, "UI"} => "1.1.1.1.1"
    }

    _encoded = Dicom.DataElements.encode(info)
    # dbg(encoded)
  end
end
