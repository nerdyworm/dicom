defmodule Dicom.PDataTf do
  def decode(<<0x04, _, length::32, data::binary>>) do
    case Dicom.Utils.split(data, length) do
      {:ok, pvd_items_data, rest} ->
        {:ok, decode_items(pvd_items_data, []), rest}
    end
  end

  def decode_items(<<>>, acc) do
    Enum.reverse(acc)
  end

  def decode_items(data, acc) do
    case decode_pvd_item(data) do
      {:ok, item, rest} ->
        decode_items(rest, [item | acc])
    end
  end

  def decode_pvd_item(<<length::32, data::binary>>) do
    case Dicom.Utils.split(data, length) do
      {:ok, <<pr_cid, fragment::binary>>, rest} ->
        {:ok, last?, command?, data} = decode_fragment(fragment)
        {:ok, {pr_cid, last?, command?, data}, rest}
    end
  end

  def decode_fragment(<<0::6, b1::1, b2::1, data::binary>>) do
    {:ok, b1 == 1, b2 == 1, data}
  end

  def encode(%{pr_cid: pr_cid, is_last: _is_last, is_command: _is_command, pdv_data: pdv_data}) do
    fragment = <<0::size(6), 1::size(1), 1::size(1), pdv_data::binary>>
    data = <<pr_cid, fragment::binary>>
    pdv_item = <<byte_size(data)::32, data::binary>>

    # payload = <<pr_cid, 0::6, 1::1, 1::1, pdv_data::binary>>
    <<0x04, 0, byte_size(pdv_item)::32, pdv_item::binary>>
  end
end
