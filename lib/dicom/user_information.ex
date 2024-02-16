defmodule Dicom.UserInformation do
  def decode(<<0x50, _, _length::16, data::binary>>) do
    with {:ok, max, rest} <- decode_max_length(data),
         {:ok, class, rest} <- decode_implementation_class(rest),
         {:ok, version_name, _} <- decode_version_name(rest) do
      {:ok, max, class, version_name}
    end
  end

  def decode_max_length(<<0x51, 0, 4::16, max::32, rest::binary>>) do
    {:ok, max, rest}
  end

  def decode_implementation_class(<<0x52, 0, length::16, data::binary>>) do
    Dicom.Utils.split(data, length)
  end

  def decode_version_name(<<0x55, 0, length::16, data::binary>>) do
    Dicom.Utils.split(data, length)
  end
end
