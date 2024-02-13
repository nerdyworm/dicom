defmodule Dicom.AssociateAc do
  def encode(called_ae, calling_ae, r, supported_contexts, max_pdu_size, class, version_name) do
    variable_items =
      Dicom.VariableItemsAccept.encode(supported_contexts, max_pdu_size, class, version_name)

    payload = <<
      1::16,
      0::16,
      called_ae::binary,
      calling_ae::binary,
      r::binary,
      variable_items::binary
    >>

    <<0x02, 0, byte_size(payload)::32, payload::binary>>
  end
end
