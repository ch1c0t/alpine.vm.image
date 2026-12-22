include Fstab
include Network
include Services
include ConfiguredServices
include ConsoleFont
include GuestAgent

def initialize(config : Config, root : String, uuid : String)
  @config = config
  @root = root
  @uuid = uuid
end

def write
  fstab
  network
  console_font
  guest_agent
  services
end
