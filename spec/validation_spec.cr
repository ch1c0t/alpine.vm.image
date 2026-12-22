require "./spec_helper"

describe AlpineVMImage::Config do
  it "rejects BIOS on aarch64" do
    config = AlpineVMImage::Config.from_yaml(
      "alpine:\n  arch: aarch64\n"
    )
    expect_raises(ArgumentError, "BIOS requires x86_64") do
      config.validate!
    end
  end

  it "rejects unsafe OpenRC service names" do
    config = AlpineVMImage::Config.from_yaml(
      "alpine:\n  services:\n    default: [../outside]\n"
    )
    expect_raises(ArgumentError, "invalid OpenRC services") do
      config.validate!
    end
  end
end
