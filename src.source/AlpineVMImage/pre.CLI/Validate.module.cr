def validate(path : String) : Nil
  config = Config.from_yaml(File.read(path))
  config.validate!
  puts "Configuration is valid."
end
