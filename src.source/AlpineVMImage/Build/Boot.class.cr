include Initfs
include SerialConsole
include BIOS
include UEFI

def initialize(config : Config, root : String, uuid : String,
               device : String, log : IO)
  @config = config
  @root = root
  @uuid = uuid
  @device = device
  @log = log
end

def run
  initfs
  @config.image.boot_mode == "BIOS" ? bios : uefi
end
