include Fstab
include Network
include Services

def initialize(config : Config, root : String, uuid : String)
  @config = config
  @root = root
  @uuid = uuid
end

def write
  fstab
  network
  services
end
