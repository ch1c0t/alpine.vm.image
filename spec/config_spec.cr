require "./spec_helper"

describe AlpineVMImage::Config do
  it "loads YAML defaults" do
    text = "image:\n  path: test.qcow2\n"
    config = AlpineVMImage::Config.from_yaml(text)
    config.image.path.should eq("test.qcow2")
    config.alpine.arch.should eq("x86_64")
  end

  it "loads nested YAML values" do
    text = "image:\n  boot_mode: UEFI\n"
    text += "alpine:\n  arch: aarch64\n"
    text += "  packages: [qemu-guest-agent]\n"
    config = AlpineVMImage::Config.from_yaml(text)
    config.validate!
    config.alpine.packages.should eq(["qemu-guest-agent"])
  end
end
