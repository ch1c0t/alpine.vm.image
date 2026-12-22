require "../spec_helper"

describe AlpineVMImage::Config do
  it "loads the ISO build configuration" do
    config = AlpineVMImage::Config.from_yaml(
      File.read("examples/alpine-virt-qga.yml")
    )
    config.validate!
    config.iso.not_nil!.tag.should eq("v3.25.1")
    config.iso.not_nil!.profile.should eq("virt")
    config.iso.not_nil!.runtime.should eq("auto")
  end

  it "accepts every supported ISO runtime" do
    %w[auto native docker].each do |runtime|
      config = AlpineVMImage::Config.from_yaml(
        "iso:\n  runtime: #{runtime}\n"
      )
      config.validate!
    end
  end
end
