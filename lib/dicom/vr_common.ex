defmodule Dicom.VrCommon do
  def encode_limit(data, length, pad_char) do
    Dicom.Utils.pad(data, pad_char)
    # padded = Dicom.Utils.pad(data, pad_char)
    # limit = length * value_multiplicity(data)
    # Dicom.Utils.limit(padded, limit)
  end

  defp backslash(92, acc), do: acc + 1
  defp backslash(_, acc), do: acc

  defp value_multiplicity(data) do
    str = :erlang.binary_to_list(data)
    Enum.reduce(str, 1, &backslash/2)
  end
end
