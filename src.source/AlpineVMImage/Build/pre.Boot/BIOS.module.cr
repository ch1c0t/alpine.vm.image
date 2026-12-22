private def serial_console(data)
  data.lines.map do |line|
    case line
    when /^#?\s*default_kernel_opts=/
      options = line.split("=", 2)[1].strip
      options = options.gsub(/\A["']|["']\z/, "")
      values = options.split.reject { |value| value == "quiet" }
      values.concat(["console=tty0", "console=ttyS0,115200"])
      "default_kernel_opts=\"#{values.uniq.join(" ")}\"\n"
    when /^#?\s*serial_port=/
      "serial_port=0\n"
    when /^#?\s*serial_baud=/
      "serial_baud=115200\n"
    else
      "#{line}\n"
    end
  end.join
end

private def bios
  path = File.join(@root, "etc/update-extlinux.conf")
  data = File.read(path)
  data = data.lines.map do |line|
    case line
    when /^#?\s*root=/
      "root=UUID=#{@uuid}\n"
    when /^#?\s*default=/
      "default=#{@config.alpine.kernel}\n"
    else
      "#{line}\n"
    end
  end.join
  File.write(path, serial_console(data))
  Host::Command.run!("chroot",
    [@root, "extlinux", "--install", "/boot"], @log)
  Host::Command.run!("chroot", [@root, "update-extlinux"], @log)
  install_gpt_mbr if @config.image.partition
end

private def install_gpt_mbr
  source = File.join(@root, "usr/share/syslinux/gptmbr.bin")
  args = ["if=#{source}", "of=#{@device}", "bs=440", "count=1"]
  args << "conv=notrunc"
  Host::Command.run!("dd", args, @log)
  Host::Command.run!("sync", [] of String, @log)
end
