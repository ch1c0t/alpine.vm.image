private def guest_agent
  return unless @config.alpine.services.values.any? do |names|
    names.includes?("qemu-guest-agent")
  end
  modules = File.join(@root, "etc/modules")
  FileUtils.mkdir_p(File.dirname(modules))
  text = File.file?(modules) ? File.read(modules) : ""
  unless text.lines.any? { |line| line.strip == "virtio_console" }
    File.open(modules, "a") { |file| file.puts("virtio_console") }
  end
  config = File.join(@root, "etc/conf.d/qemu-guest-agent")
  FileUtils.mkdir_p(File.dirname(config))
  File.write(config, <<-CONFIG)
GA_METHOD="virtio-serial"
GA_PATH="$(for name in /sys/class/virtio-ports/*/name; do
  [ -r "$name" ] || continue
  [ "$(cat "$name")" = "org.qemu.guest_agent.0" ] || continue
  dir=${name%/name}
  printf '/dev/%s\n' "${dir##*/}"
  break
done)"
CONFIG
end
