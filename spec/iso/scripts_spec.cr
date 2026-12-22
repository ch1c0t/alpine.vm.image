require "../spec_helper"

describe AlpineVMImage::Build::ISO::Scripts do
  it "generates a Virt profile with the configured packages" do
    config = AlpineVMImage::Config.from_yaml(
      File.read("examples/alpine-virt-qga.yml")
    )
    scripts = AlpineVMImage::Build::ISO::Scripts.new(config)
    scripts.profile_script.should contain("profile_virt")
    scripts.profile_script.should contain("qemu-guest-agent")
  end

  it "generates a live overlay that enables the guest agent" do
    config = AlpineVMImage::Config.from_yaml(
      File.read("examples/alpine-virt-qga.yml")
    )
    overlay = AlpineVMImage::Build::ISO::Scripts.new(config).overlay_script
    overlay.should contain("qemu-guest-agent default")
    overlay.should contain("virtio_console")
    overlay.should contain("qemu-guest-agent-openrc")
  end
end
