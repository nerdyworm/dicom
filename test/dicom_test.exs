defmodule DicomTest do
  use ExUnit.Case
  doctest Dicom

  test "paring dicom files" do
    file = parse("test/fixtures/test.dcm")
    dbg(file)
  end

  def parse(file_path) do
    with {:ok, file} <- File.open(file_path, [:binary]),
         :ok <- validate_dicom(file) do
      parse_tags(file)
    else
      error -> IO.puts("Error: #{inspect(error)}")
    end
  end

  defp validate_dicom(file) do
    file
    |> IO.binread(132)
    |> case do
      <<_preamble::binary-size(128), "DICM">> ->
        :ok

      _ ->
        {:error, :not_a_dicom_file}
    end
  end

  def parse_tags(file) do
    IO.puts("parsin")
    parse_tags(file, [])
  end

  # defp parse_tags(<<>>, tags) do
  #   Enum.reverse(tags)
  # end

  defp parse_tags(file, tags) do
    case IO.binread(file, 2 + 2 + 2 + 2) do
      :eof ->
        tags

      <<group::little-unsigned-16, element::little-unsigned-16, rest::binary>> ->
        do_parse(file, tags, group, element, rest)
    end
  end

  def do_parse(file, tags, group, element, <<"UL", length::little-unsigned-16>>) do
    value = IO.binread(file, length)
    new_tag = %{group: group, element: element, vr: "UL", length: length, value: value}
    parse_tags(file, [new_tag | tags])
  end

  def do_parse(file, tags, group, element, <<"OB", _::size(16)>>) do
    <<length::little-unsigned-32>> = IO.binread(file, 4)
    value = IO.binread(file, length)
    value = :erlang.binary_to_list(value)
    new_tag = %{group: group, element: element, vr: "OB", length: 4, value: value}
    parse_tags(file, [new_tag | tags])
  end

  def do_parse(file, tags, group, element, <<"OW", _::size(16)>>) do
    <<length::little-unsigned-32>> = IO.binread(file, 4)
    _value = IO.binread(file, length)
    new_tag = %{group: group, element: element, vr: "OW", length: 4, value: {:binary, length}}
    parse_tags(file, [new_tag | tags])
  end

  def do_parse(file, tags, group, element, <<vr::binary-size(2), length::little-unsigned-16>>) do
    value = IO.binread(file, length)
    new_tag = %{group: group, element: element, vr: vr, length: length, value: value}
    parse_tags(file, [new_tag | tags])
  end
end
