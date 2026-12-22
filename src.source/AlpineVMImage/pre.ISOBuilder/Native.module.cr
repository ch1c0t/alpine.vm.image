private def run_native(output : String) : Nil
  require_alpine_host
  require_native_tools
  Host::Command.run!(
    "sh", [File.join(@run_dir, "build.sh"), @run_dir, output], @log
  )
end

private def require_alpine_host : Nil
  return if File.file?("/etc/alpine-release")
  raise Exception.new("native ISO builds require an Alpine Linux host")
end

private def require_native_tools : Nil
  required = %w[
    abuild-keygen abuild-sign apk git openssl fakeroot update-kernel
    xorrisofs mksquashfs mformat mcopy grub-mkimage
  ]
  required += %w[sha256sum sha512sum] if @config.iso.not_nil!.checksum
  missing = required.reject { |name| command_available?(name) }
  return if missing.empty?
  raise Exception.new("missing native ISO tools: #{missing.join(", ")}")
end

private def command_available?(name : String) : Bool
  Process.run("sh", ["-c", "command -v #{name} >/dev/null 2>&1"]).success?
end
