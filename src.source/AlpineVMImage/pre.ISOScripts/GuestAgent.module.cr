private def overlay_guest_agent(io)
  io << "makefile root:root 0644 \"$tmp/etc/modules\" <<EOF\n"
  io << "virtio_console\nEOF\n"
  io << "mkdir -p \"$tmp/etc/conf.d\"\n"
  io << "makefile root:root 0644 \"$tmp/etc/conf.d/qemu-guest-agent\" "
  io << "<<'EOF'\n"
  io << "GA_METHOD=\"virtio-serial\"\n"
  io << "GA_PATH=\"$(for name in /sys/class/virtio-ports/*/name; do\n"
  io << "  [ -r \"$name\" ] || continue\n"
  io << "  [ \"$(cat \"$name\")\" = \"org.qemu.guest_agent.0\" ] || continue\n"
  io << "  device=\"$(basename \"$(dirname \"$name\")\")\"\n"
  io << "  printf '/dev/%s\\n' \"$device\"\n"
  io << "  break\ndone)\"\nEOF\n"
end
