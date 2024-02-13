defmodule Dicom.PresentationContextRequest do
  def decode(<<32, _, _length::size(16), payload::binary>>) do
    <<pr_cid, _, _, _, what_how::binary>> = payload

    try_decode(pr_cid, what_how)
  end

  def try_decode(pr_cid, data) do
    {:ok, abstract_synax, rest} = Dicom.AbstractSyntax.decode(data)
    {:ok, transfer_synax, rest} = Dicom.TransferSyntax.decode_list(rest)
    {:ok, pr_cid, abstract_synax, transfer_synax, rest}
  end
end
