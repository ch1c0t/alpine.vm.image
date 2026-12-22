private def find_free(log : IO) : String
  find = -> {
    0.upto(15).find do |index|
      path = "/dev/nbd#{index}"
      next false unless File.exists?(path)
      out = IO::Memory.new
      status = Process.run("blockdev", ["--getsize64", path], output: out)
      status.success? && out.to_s.strip == "0"
    end
  }
  index = find.call
  unless index
    System::Command.run!("modprobe", ["nbd", "max_part=16"], log)
    sleep 1.seconds
    index = find.call
  end
  raise System::Error.new("No free NBD device") unless index
  "/dev/nbd#{index}"
end
