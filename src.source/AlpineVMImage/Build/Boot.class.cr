class Boot
  include Initfs
  include BIOS
  include UEFI

  def initialize(config, root, uuid, log)
    @config = config
    @root = root
    @uuid = uuid
    @log = log
  end

  def run
    initfs
    @config.image.boot_mode == "BIOS" ? bios : uefi
  end
end
