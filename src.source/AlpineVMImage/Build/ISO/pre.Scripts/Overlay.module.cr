def overlay_script : String
  String.build do |io|
    overlay_header(io)
    overlay_world(io)
    overlay_services(io)
    overlay_guest_agent(io) if guest_agent?
    io << "tar -c -C \"$tmp\" etc | gzip -9n > \"$HOSTNAME.apkovl.tar.gz\"\n"
  end
end

private def overlay_header(io)
  io << "#!/bin/sh -e\nHOSTNAME=\"$1\"\n"
  io << "tmp=\"$(mktemp -d)\"\ntrap 'rm -rf \"$tmp\"' EXIT\n"
  io << "makefile() { OWNER=\"$1\"; PERMS=\"$2\"; FILE=\"$3\"; "
  io << "cat > \"$FILE\"; chown \"$OWNER\" \"$FILE\"; "
  io << "chmod \"$PERMS\" \"$FILE\"; }\n"
  io << "rc_add() { mkdir -p \"$tmp/etc/runlevels/$2\"; "
  io << "ln -sf \"/etc/init.d/$1\" \"$tmp/etc/runlevels/$2/$1\"; }\n"
  io << "mkdir -p \"$tmp/etc/network\" \"$tmp/etc/apk\"\n"
  io << "makefile root:root 0644 \"$tmp/etc/hostname\" <<EOF\n"
  io << "$HOSTNAME\nEOF\n"
  io << "makefile root:root 0644 \"$tmp/etc/network/interfaces\" <<EOF\n"
  io << "auto lo\niface lo inet loopback\nauto eth0\n"
  io << "iface eth0 inet dhcp\nEOF\n"
end

private def overlay_world(io)
  io << "makefile root:root 0644 \"$tmp/etc/apk/world\" <<EOF\n"
  io << "alpine-base\n"
  packages.each { |name| io << "#{name}\n" }
  io << "EOF\n"
end

private def overlay_services(io)
  services = {
    "sysinit"  => %w(devfs dmesg mdev hwdrivers modloop),
    "boot"     => %w(hwclock modules sysctl hostname bootmisc syslog),
    "shutdown" => %w(mount-ro killprocs savecache),
  }
  services.each do |level, names|
    names.each { |name| io << "rc_add #{name} #{level}\n" }
  end
  @config.alpine.services.each do |level, names|
    names.each { |name| io << "rc_add #{name} #{level}\n" }
  end
end
