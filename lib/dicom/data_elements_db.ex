defmodule Dicom.DataElementsDb do
  [
    {0x0, 0x0, "UL"},
    {0x0, 0x02, "UI"},
    {0x0, 0x100, "US"},
    {0x0, 0x110, "US"},
    {0x0, 0x700, "US"},
    {0x0, 0x800, "US"},
    {0x0, 0x1000, "UI"},
    {0x0, 0x1030, "AE"},
    {0x0, 0x1031, "US"}
  ]
  |> Enum.map(fn {group, element, vr} ->
    def get(unquote(group), unquote(element)), do: unquote(vr)
  end)
end
