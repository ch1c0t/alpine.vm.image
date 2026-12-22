def overlay_script : String
  String.build do |io|
    overlay_header(io)
    overlay_world(io)
    overlay_services(io)
    overlay_guest_agent(io) if guest_agent?
    io << "tar -c -C \"$tmp\" etc | gzip -9n > "
    io << "\"$HOSTNAME.apkovl.tar.gz\"\n"
  end
end
