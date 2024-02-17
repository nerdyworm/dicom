defmodule Dicom.DataElements do
  defmodule Element do
    defstruct group: nil, element: nil, vr: nil, value: nil
  end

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

  def elements_to_map(elements) when is_list(elements) do
    Enum.map(elements, fn %{group: group, element: element, value: value} = e ->
      {{group, element}, value}
    end)
    |> Enum.into(%{})
  end

  # command group is always implicit little or something
  def decode(encoding, data) when is_tuple(encoding) and is_binary(data) do
    decode(encoding, data, [])
  end

  def decode(_, <<>>, acc) do
    Enum.reverse(acc)
  end

  def decode({:explicit, :little}, <<group::little-16, element::little-16, vr::binary-size(2), rest::binary>>, acc) do
    decode({:explicit, :little}, group, element, vr, rest, acc)
  end

  def decode({:implicit, :little}, <<group::little-16, element::little-16, rest::binary>>, acc) do
    vr = Dicom.DataElementsDb.get(group, element)
    decode({:implicit, :little}, group, element, vr, rest, acc)
  end

  def decode({:implicit, :little}, group, element, "UL", <<_::32, value::little-unsigned-32, rest::binary>>, acc) do
    element = %Element{group: group, element: element, vr: "UL", value: value}
    decode({:implicit, :little}, rest, [element | acc])
  end

  def decode({:implicit, :little}, group, element, "UI", <<length::little-unsigned-32, value::binary-size(length), rest::binary>>, acc) do
    value = Dicom.Utils.trim(value)
    element = %Element{group: group, element: element, vr: "UI", value: value}
    decode({:implicit, :little}, rest, [element | acc])
  end

  def decode({:implicit, :little}, group, element, "US", <<_::little-unsigned-32, value::little-unsigned-16, rest::binary>>, acc) do
    element = %Element{group: group, element: element, vr: "US", value: value}
    decode({:implicit, :little}, rest, [element | acc])
  end

  def decode({:explicit, :little}, group, element, "OB", <<_::size(16), length::little-unsigned-32, value::binary-size(length), rest::binary>>, acc) do
    value = :erlang.binary_to_list(value)
    element = %Element{group: group, element: element, vr: "OB", value: value}
    decode({:explicit, :little}, rest, [element | acc])
  end

  def decode({:explicit, :little}, group, element, "UI", <<length::little-unsigned-16, value::binary-size(length), rest::binary>>, acc) do
    value = Dicom.Utils.trim(value)
    element = %Element{group: group, element: element, vr: "UI", value: value}
    decode({:explicit, :little}, rest, [element | acc])
  end

  def decode({:explicit, :little}, group, element, "UL", <<_::16, value::little-unsigned-32, rest::binary>>, acc) do
    element = %Element{group: group, element: element, vr: "UL", value: value}
    decode({:explicit, :little}, rest, [element | acc])
  end

  def decode({:explicit, :little}, group, element, "SH", <<length::little-unsigned-16, value::binary-size(length), rest::binary>>, acc) do
    value = Dicom.Utils.trim(value)
    element = %Element{group: group, element: element, vr: "UI", value: value}
    decode({:explicit, :little}, rest, [element | acc])
  end

  def decode({:explicit, :little}, group, element, "CS", <<length::little-unsigned-16, value::binary-size(length), rest::binary>>, acc) do
    element = %Element{group: group, element: element, vr: "CS", value: value}
    decode({:explicit, :little}, rest, [element | acc])
  end

  def decode({:explicit, :little}, group, element, "PN", <<length::little-unsigned-16, value::binary-size(length), rest::binary>>, acc) do
    element = %Element{group: group, element: element, vr: "PN", value: value}
    decode({:explicit, :little}, rest, [element | acc])
  end

  def decode({:explicit, :little}, group, element, "AE", <<length::little-unsigned-16, value::binary-size(length), rest::binary>>, acc) do
    element = %Element{group: group, element: element, vr: "AE", value: value}
    decode({:explicit, :little}, rest, [element | acc])
  end

  def decode({:explicit, :little}, group, element, "DA", <<length::little-unsigned-16, value::binary-size(length), rest::binary>>, acc) do
    element = %Element{group: group, element: element, vr: "DA", value: value}
    decode({:explicit, :little}, rest, [element | acc])
  end

  def decode({:explicit, :little}, group, element, "TM", <<length::little-unsigned-16, value::binary-size(length), rest::binary>>, acc) do
    element = %Element{group: group, element: element, vr: "TM", value: value}
    decode({:explicit, :little}, rest, [element | acc])
  end

  def decode({:explicit, :little}, group, element, "DS", <<length::little-unsigned-16, value::binary-size(length), rest::binary>>, acc) do
    element = %Element{group: group, element: element, vr: "DS", value: value}
    decode({:explicit, :little}, rest, [element | acc])
  end

  def decode({:explicit, :little}, group, element, "LO", <<length::little-unsigned-16, value::binary-size(length), rest::binary>>, acc) do
    element = %Element{group: group, element: element, vr: "LO", value: :erlang.binary_to_list(value)}
    decode({:explicit, :little}, rest, [element | acc])
  end

  def decode({:explicit, :little}, group, element, "IS", <<length::little-unsigned-16, value::binary-size(length), rest::binary>>, acc) do
    element = %Element{group: group, element: element, vr: "IS", value: :erlang.binary_to_list(value)}
    decode({:explicit, :little}, rest, [element | acc])
  end

  def decode({:explicit, :little}, group, element, "US", <<_::size(16), value::unsigned-integer-16, rest::binary>>, acc) do
    element = %Element{group: group, element: element, vr: "US", value: value}
    decode({:explicit, :little}, rest, [element | acc])
  end

  # This needs to pick 8 or 16 bit decoding depending on another tag
  def decode({:explicit, :little}, group, element, "OW", <<rest::binary>>, acc) do
    value = decode_ow({:explicit, :little}, rest)
    element = %Element{group: group, element: element, vr: "OW", value: value}
    decode({:explicit, :little}, <<>>, [element | acc])
  end

  def decode_ow({a, :little}, data) do
    decode_ow({a, :little}, data, [])
  end

  def decode_ow(_, <<>>, acc) do
    Enum.reverse(acc)
  end

  def decode_ow({a, :little}, <<value::little-signed-16, rest::binary>>, acc) do
    decode_ow({a, :little}, rest, [value | acc])
  end

  def decode_ow({a, :big}, <<value::big-unsigned-16, rest::binary>>, acc) do
    decode_ow({a, :big}, rest, [value | acc])
  end
end

defimpl Inspect, for: Dicom.DataElements.Element do
  def inspect(struct, _opts) do
    "(#{Integer.to_string(struct.group, 16)},#{Integer.to_string(struct.element, 16)}) [#{struct.vr}] #{inspect(struct.value)}"
  end
end
