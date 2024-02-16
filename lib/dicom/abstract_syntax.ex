defmodule Dicom.AbstractSyntax do
  @verification "1.2.840.10008.1.1"
  @secondary_capture "1.2.840.10008.5.1.4.1.1.7"
  @ct_image_storage "1.2.840.10008.5.1.4.1.1.2"
  @mr_image_storage "1.2.840.10008.5.1.4.1.1.4"
  @print_job "1.2.840.10008.5.1.1.14"
  @grayscale_presentation_state "1.2.840.10008.5.1.4.1.1.11.1"
  @color_presentation_state "1.2.840.10008.5.1.4.1.1.11.2"
  @pseudocolor_presentation_state "1.2.840.10008.5.1.4.1.1.11.3"

  def verification, do: @verification
  def secondary_capture, do: @secondary_capture
  def ct_image_storage, do: @ct_image_storage
  def mr_image_storage, do: @mr_image_storage
  def print_job, do: @print_job
  def grayscale_presentation_state, do: @grayscale_presentation_state
  def color_presentation_state, do: @color_presentation_state
  def pseudocolor_presentation_state, do: @pseudocolor_presentation_state

  def decode(<<48, _, length::size(16), data::binary>>) do
    nb_bytes = byte_size(data)
    string = :binary.part(data, 0, length)
    rest = :binary.part(data, length, nb_bytes - length)
    {:ok, string, rest}
  end
end
