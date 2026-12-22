include Initfs
include BIOS
include UEFI

def initialize(config : Config, root : String, uuid : String, log : IO)
  @config = config
  @root = root
  @uuid = uuid
  @log = log
end

def run
  initfs
  @config.image.boot_mode == "BIOS" ? bios : uefi
end
