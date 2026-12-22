private def configure
  Boot.new(@config, @root, @uuid, @device, @log).run
  SystemConfig.new(@config, @root, @uuid).write
end
