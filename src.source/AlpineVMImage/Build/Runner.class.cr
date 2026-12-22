include Execute

def initialize(config : Config, run_dir : String, log : IO)
  @config = config
  @run_dir = run_dir
  @log = log
end

def run
  image = ImageFile.new(@config, @log)
  nbd = NBD.new(image, @config.image.format, @log)
  build(nbd)
end
