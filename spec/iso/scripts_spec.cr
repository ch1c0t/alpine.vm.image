require "../spec_helper"

describe AlpineVMImage::ISOScripts do
  it "generates a Virt profile with the configured packages" do
    config = AlpineVMImage::Config.from_yaml(
      File.read("examples/alpine-virt-qga.yml")
    )
    scripts = AlpineVMImage::ISOScripts.new(config)
    scripts.profile_script.should contain("profile_virt")
    scripts.profile_script.should contain("qemu-guest-agent")
  end

  it "generates a live overlay that enables the guest agent" do
    config = AlpineVMImage::Config.from_yaml(
      File.read("examples/alpine-virt-qga.yml")
    )
    overlay = AlpineVMImage::ISOScripts.new(config).overlay_script
    overlay.should contain("qemu-guest-agent default")
    overlay.should contain("virtio_console")
    overlay.should contain("qemu-guest-agent-openrc")
  end
end
