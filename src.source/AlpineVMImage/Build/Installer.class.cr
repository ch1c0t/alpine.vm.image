include Repositories
include VirtualMounts
include Packages
include Configure

def initialize(config : Config, mounts : Mounts, log : IO)
  @config = config
  @root = mounts.root
  @uuid = mounts.root_uuid
  @device = mounts.device
  @log = log
  @virtual_mounted = [] of String
end

def run
  repositories
  @virtual_mounted.clear
  begin
    virtual_mounts
    packages
    configure
  ensure
    unmount_virtual
  end
end
