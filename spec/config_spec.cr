require "./spec_helper"

describe AlpineVMImage::Config do
  it "loads YAML defaults" do
    text = "image:\n  path: test.qcow2\n"
    config = AlpineVMImage::Config.from_yaml(text)
    config.image.path.should eq("test.qcow2")
    config.image.partition.should be_false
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

  it "loads guest services and the console font" do
    text = "alpine:\n  services:\n    default: [qemu-guest-agent]\n"
    text += "  console_font: ter-124n\n"
    config = AlpineVMImage::Config.from_yaml(text)
    config.alpine.services["default"].should eq(["qemu-guest-agent"])
    config.alpine.console_font.should eq("ter-124n")
  end

  it "loads the BIOS GPT option" do
    text = "image:\n  partition: true\n"
    config = AlpineVMImage::Config.from_yaml(text)
    config.image.partition.should be_true
  end
end
