class NBD
  getter device : String
  include Find

  def initialize(image : ImageFile, format : String, log : IO)
    @device = find_free(log)
    args = ["--connect=#{@device}", "--cache=writeback"]
    args += ["--format=#{format}", image.path]
    System::Command.run!("qemu-nbd", args, log)
    sleep 1.seconds
  end

  def close(log : IO)
    System::Command.run!("qemu-nbd", ["--disconnect", @device], log)
  end
end
