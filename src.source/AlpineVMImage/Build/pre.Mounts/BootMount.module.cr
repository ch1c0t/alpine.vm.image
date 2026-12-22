private def mount_boot(layout, log)
  return unless device = layout.boot_device
  path = File.join(@root, "boot")
  FileUtils.mkdir_p(path)
  System::Command.run!("mount", [device, path], log)
  @boot = path
end
