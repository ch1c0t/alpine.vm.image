include Fstab
include Network
include Services
include ConfiguredServices
include ConsoleFont

def initialize(config : Config, root : String, uuid : String)
  @config = config
  @root = root
  @uuid = uuid
end

def write
  fstab
  network
  console_font
  services
end
