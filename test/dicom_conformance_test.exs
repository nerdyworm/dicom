defmodule DicomConformanceTest do
  use ExUnit.Case

  test "test supported" do
    contexts = [
      {69, Dicom.AbstractSyntax.verification(), [Dicom.TransferSyntax.implicit_little_endian()]},
      {70, Dicom.AbstractSyntax.verification(), [Dicom.TransferSyntax.explicit_little_endian()]},
      {71, Dicom.AbstractSyntax.verification(), [Dicom.TransferSyntax.explicit_little_endian(), Dicom.TransferSyntax.implicit_little_endian()]},
      {72, "nothing", ["no matches"]},
      {73, "nothing", [Dicom.TransferSyntax.explicit_big_endian()]},
      {74, Dicom.AbstractSyntax.ct_image_storage(), [Dicom.TransferSyntax.explicit_big_endian()]}
    ]

    assert {:ok,
            [
              {69, "1.2.840.10008.1.2"},
              {70, "1.2.840.10008.1.2.1"},
              {71, "1.2.840.10008.1.2.1"},
              {74, "1.2.840.10008.1.2.2"}
            ],
            %{
              69 => {:verification, {:implicit, :little}},
              70 => {:verification, {:explicit, :little}},
              71 => {:verification, {:explicit, :little}},
              74 => {:image_storage, {:explicit, :big}}
            }} =
             Dicom.Conformance.supported(contexts)
  end
end
