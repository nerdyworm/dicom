defmodule Dicom.ApplicationContextName do
  def decode(_, <<16, _, length::size(16), data::binary>>) do
    Dicom.Utils.split(data, length)
  end
end
