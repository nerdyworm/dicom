defmodule Dicom.DataElements do
  def encode(elements) when is_map(elements) do
    encode(Map.to_list(elements))
  end

  def encode(elements) when is_list(elements) do
    elements = Enum.sort(elements)
    # extract extra?
    encode(elements, <<>>)
  end

  def encode([], acc) do
    acc
  end

  def encode([{{group, element, vr}, value} | rest], acc) do
    encoded = encode(group, element, vr, value)
    encode(rest, <<acc::binary, encoded::binary>>)
  end

  def encode(group, element, "UI", data) do
    encode_common(group, element, "UI", Dicom.VrCommon.encode_limit(data, 64, 0))
  end

  def encode(group, element, "US", data) do
    encode_common(group, element, "US", <<data::16-little>>)
  end

  def encode(group, element, "UL", data) do
    encode_common(group, element, "UL", <<data::32-little>>)
  end

  # imlicity, no vr encoding
  def encode_common(group, element, _, data) do
    nb_bytes = byte_size(data)
    <<group::16-little, element::16-little, nb_bytes::32-little, data::binary>>
  end

  # command group is always implicit little or something
  # def decode(<<0::16, rest::binary>>) do
  #   dbg(rest, limit: :infinity)
  #   decode(rest, [])
  # end

  def decode(data) do
    dbg(data, limit: :infinity)
    decode(data, [])
  end

  def decode(<<>>, acc) do
    acc
  end

  def decode(<<group::little-16, element::little-16, rest::binary>>, acc) do
    dbg({:decode, group, element})
    decode(group, element, rest, acc)
  end

  # implicit dcoding, lol
  def decode(0, 0, rest, acc) do
    <<length::little-unsigned-32, value::little-unsigned-32, rest::binary>> = rest
    element = %{group: 0, element: 0, vr: "UL", value: value, length: length}
    decode(rest, [element | acc])
  end

  def decode(0, 2, rest, acc) do
    <<length::little-unsigned-32, value::binary-size(length), rest::binary>> = rest
    value = Dicom.Utils.trim(value)
    element = %{group: 0, element: 0, vr: "UI", value: value, length: length}
    dbg(element)
    dbg(rest, limit: :infinity)
    decode(rest, [element | acc])
  end

  def decode(
        group,
        element,
        <<length::little-unsigned-32, rest::binary>>,
        acc
      ) do
    dbg({group, element, length})
    <<value::binary-size(length), rest::binary>> = rest
    element = %{group: group, element: element, vr: "??", value: value}
    dbg(element)

    decode(rest, [element | acc])
  end
end
