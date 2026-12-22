require "./spec_helper"

describe AlpineVMImage::Build::SystemConfig do
  it "rejects configured services without an init script" do
    root = "/tmp/alpine-vm-image-missing-#{Process.pid}"
    FileUtils.rm_rf(root)
    FileUtils.mkdir_p(File.join(root, "etc"))
    config = AlpineVMImage::Config.from_yaml(
      "alpine:\n  services:\n    default: [missing-service]\n"
    )
    expect_raises(Exception, "OpenRC service is missing") do
      AlpineVMImage::Build::SystemConfig.new(config, root, "uuid").write
    end
    FileUtils.rm_rf(root)
  end
end
