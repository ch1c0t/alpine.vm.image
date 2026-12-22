class SystemConfig
  include Fstab
  include Network
  include Services

  def initialize(config, root, uuid)
    @config = config
    @root = root
    @uuid = uuid
  end

  def write
    fstab
    network
    services
  end
end
