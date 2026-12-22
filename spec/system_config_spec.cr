require "./spec_helper"

describe AlpineVMImage::Build::SystemConfig do
  it "enables the guest agent and configures the console font" do
    root = "/tmp/alpine-vm-image-#{Process.pid}"
    FileUtils.rm_rf(root)
    FileUtils.mkdir_p(File.join(root, "etc/init.d"))
    FileUtils.mkdir_p(File.join(root, "usr/share/consolefonts"))
    %w(qemu-guest-agent consolefont).each do |name|
      File.write(File.join(root, "etc/init.d", name), "")
    end
    font = File.join(root, "usr/share/consolefonts/ter-124n.psf.gz")
    File.write(font, "")
    config = AlpineVMImage::Config.from_yaml(
      "alpine:\n  services:\n    default: [qemu-guest-agent]\n" +
      "  console_font: ter-124n\n"
    )
    config.validate!
    AlpineVMImage::Build::SystemConfig.new(config, root, "uuid").write
    qga = File.join(root, "etc/runlevels/default/qemu-guest-agent")
    File.symlink?(qga).should be_true
    File.readlink(qga).should eq("/etc/init.d/qemu-guest-agent")
    conf = File.join(root, "etc/conf.d/consolefont")
    File.read(conf).should eq("consolefont=\"ter-124n\"\n")
    agent = File.read(File.join(root, "etc/conf.d/qemu-guest-agent"))
    agent.should contain("/sys/class/virtio-ports/*/name")
    agent.should contain("org.qemu.guest_agent.0")
    modules = File.read(File.join(root, "etc/modules"))
    modules.should contain("virtio_console")
    font_link = File.join(root, "etc/runlevels/boot/consolefont")
    File.symlink?(font_link).should be_true
    FileUtils.rm_rf(root)
  end
end
