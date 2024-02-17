defmodule DicomTest do
  use ExUnit.Case
  doctest Dicom

  test "parsing the entire thing in memory :(" do
    data = parse2("test/fixtures/ct.dcm")
    image = List.last(data)
    create_image_with_windowing(image.value, 50, 75, "/home/ben/Desktop/16.raw")
  end

  def create_image_with_windowing(data, window_level, window_width, path) do
    lower_bound = window_level - div(window_width, 2)
    upper_bound = window_level + div(window_width, 2)

    pixel_data =
      Enum.reduce(data, <<>>, fn pixel, acc ->
        intercept = 0
        slope = 1
        pixel = pixel * slope + intercept

        pixel =
          cond do
            pixel < lower_bound -> 0
            pixel > upper_bound -> 255
            true -> scale_pixel(pixel, lower_bound, upper_bound, window_width)
          end

        acc <> <<pixel::unsigned-integer-8>>
      end)

    # Create the PGM header
    header = "P5\n512 512\n255\n"

    # Combine the header and the pixel data
    pgm_content = header <> pixel_data

    # Write the PGM content to a file
    File.write(path, pgm_content)
  end

  defp scale_pixel(pixel, lower_bound, upper_bound, _) do
    # Ensure scaling is correctly applied
    normalized_pixel = pixel - lower_bound
    window_range = upper_bound - lower_bound
    scale = 255 / window_range
    round(normalized_pixel * scale)
  end

  def create_image(data, path) do
    pixel_data = Enum.reduce(data, <<>>, fn integer, acc -> acc <> <<integer::unsigned-integer-16>> end)
    # Create the PGM header
    header = "P5\n512 512\n255\n"

    # Combine the header and the pixel data
    pgm_content = header <> pixel_data

    # Write the PGM content to a file
    File.write(path, pgm_content)
  end

  def parse2(file_path) do
    with file <- File.read!(file_path),
         {:ok, data} <- validate_dicom(file) do
      {:ok, group_length, rest} = decode_file_meta(data)
      {:ok, data, rest} = Dicom.Utils.split(rest, group_length)

      header_elements = Dicom.DataElements.decode({:explicit, :little}, data)
      header_elements = Dicom.DataElements.elements_to_map(header_elements)

      %{{0x0002, 0x010} => tsuid} = header_elements

      strategy = Dicom.TransferSyntax.to_strategy(tsuid)
      Dicom.DataElements.decode(strategy, rest)
    else
      error ->
        IO.puts("Error: #{inspect(error)}")
        error
    end
  end

  def decode_file_meta(<<0x002::16-little, 0x0000::16-little, _::32, group_length::little-unsigned-32, rest::binary>>) do
    {:ok, group_length, rest}
  end

  def validate_dicom(<<_::binary-size(128), "DICM", rest::binary>>) do
    {:ok, rest}
  end

  def validate_dicom(data) do
    {:error, :not_a_dicom_file}
  end
end
