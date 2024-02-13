defmodule Dicom.PresentationContextsRequest do
  def decode(<<32, _::binary>> = data) do
    decode(data, [])
  end

  defp decode(<<>>, acc) do
    {:ok, Enum.reverse(acc), <<>>}
  end

  defp decode(<<32, _::binary>> = data, acc) do
    {:ok, id, somethign, things, rest} = Dicom.PresentationContextRequest.decode(data)

    decode(rest, [{id, somethign, things} | acc])
  end

  defp decode(rest, acc) do
    {:ok, Enum.reverse(acc), rest}
  end
end
