class ImageFile
  getter path : String

  def initialize(config : Config, log : IO)
    @path = File.expand_path(config.image.path)
    FileUtils.mkdir_p(File.dirname(@path))
    if File.exists?(@path) && !config.image.overwrite
      raise System::Error.new("Image already exists: #{@path}")
    end
    File.delete(@path) if File.exists?(@path)
    args = ["create", "-f", config.image.format]
    args += [@path, config.image.size]
    System::Command.run!("qemu-img", args, log)
  end
end
