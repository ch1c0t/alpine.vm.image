private def overlay_world(io)
  io << "makefile root:root 0644 \"$tmp/etc/apk/world\" <<EOF\n"
  io << "alpine-base\n"
  packages.each { |name| io << "#{name}\n" }
  io << "EOF\n"
end
