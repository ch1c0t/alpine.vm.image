require "../spec_helper"

describe AlpineVMImage::Config do
  it "rejects unsafe ISO filenames" do
    config = AlpineVMImage::Config.from_yaml(
      "iso:\n  filename: ../outside.iso\n"
    )
    expect_raises(ArgumentError, "invalid ISO filename") do
      config.validate!
    end
  end

  it "rejects unsupported ISO runtimes" do
    config = AlpineVMImage::Config.from_yaml(
      "iso:\n  runtime: podman\n"
    )
    expect_raises(ArgumentError, "invalid ISO runtime") do
      config.validate!
    end
  end

  it "rejects unsafe package names for generated shell scripts" do
    config = AlpineVMImage::Config.from_yaml(
      "iso: {}\nalpine:\n  packages: ['bad;command']\n"
    )
    expect_raises(ArgumentError, "invalid ISO package name") do
      config.validate!
    end
  end
end
