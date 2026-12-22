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
