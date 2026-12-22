private def find_free(log : IO) : String
  find = -> {
    0.upto(15).find do |index|
      path = "/dev/nbd#{index}"
      next false unless File.exists?(path)
      buffer = IO::Memory.new
      status = Process.run(
        "blockdev", ["--getsize64", path], output: buffer
      )
      status.success? && buffer.to_s.strip == "0"
    end
  }
  index = find.call
  unless index
    Host::Command.run!("modprobe", ["nbd", "max_part=16"], log)
    sleep 1.seconds
    index = find.call
  end
  raise Exception.new("No free NBD device") unless index
  "/dev/nbd#{index}"
end
