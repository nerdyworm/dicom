defmodule Dicom.VariableItemsAccept do
  def encode(supported_context, max_pdu_size, class, version_name) do
    application_context_name = encode_application_context_name(<<"1.2.840.10008.3.1.1.1">>)
    presentation_contects = encode_presention_contexts(supported_context)
    user_information = encode_user_information(max_pdu_size, class, version_name)
    <<application_context_name::binary, presentation_contects::binary, user_information::binary>>
  end

  def encode_application_context_name(name) do
    <<0x10, 0, byte_size(name)::size(16), name::binary>>
  end

  def encode_presention_contexts(supported_context) do
    Enum.reduce(supported_context, <<>>, fn ctx, acc ->
      encoded = encode_presention_context(ctx)
      <<acc::binary, encoded::binary>>
    end)
  end

  def encode_presention_context({pr_cid, transfer_syntax}) do
    encoded_transfer_syntax =
      <<0x40, 0, byte_size(transfer_syntax)::16, transfer_syntax::binary>>

    payload = <<pr_cid, 0, 0, 0, encoded_transfer_syntax::binary>>
    <<0x21, 0, byte_size(payload)::16, payload::binary>>
  end

  def encode_user_information(max_pdu, class, version_name) do
    a = <<0x51, 0, 4::16, max_pdu::32>>
    b = <<0x52, 0, byte_size(class)::16, class::binary>>
    c = <<0x55, 0, byte_size(version_name)::16, version_name::binary>>
    payload = <<a::binary, b::binary, c::binary>>
    <<0x50, 0, byte_size(payload)::16, payload::binary>>
  end
end
