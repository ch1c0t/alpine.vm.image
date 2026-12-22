private def configure
  Boot.new(@config, @root, @uuid, @log).run
  SystemConfig.new(@config, @root, @uuid).write
end
