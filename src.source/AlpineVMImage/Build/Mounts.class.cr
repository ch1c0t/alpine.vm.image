class Mounts
  getter root : String
  getter root_uuid : String
  getter boot : String?
  include BootMount
  include Close

  def initialize(layout : Layout, dir : String, log : IO)
    @root = File.join(dir, "root")
    @boot = nil
    FileUtils.mkdir_p(@root)
    System::Command.run!("mount", [layout.root_device, @root], log)
    args = ["-s", "UUID", "-o", "value", layout.root_device]
    @root_uuid = System::Command.capture!("blkid", args)
    mount_boot(layout, log)
  end
end
