getter device : String
getter root_device : String
getter boot_device : String?
include Partition
include Format

def initialize(device : String, config : Config, log : IO)
  @device = device
  @root_device = device
  @boot_device = nil
  partition(device, config, log)
  format(config, log)
end
