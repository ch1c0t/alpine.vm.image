class Runner
  include Execute

  def initialize(config, run_dir, log)
    @config = config
    @run_dir = run_dir
    @log = log
  end

  def run
    image = ImageFile.new(@config, @log)
    nbd = NBD.new(image, @config.image.format, @log)
    build(nbd)
  end
end
