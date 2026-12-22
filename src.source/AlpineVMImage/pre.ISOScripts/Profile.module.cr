def profile_script : String
  iso = @config.iso.not_nil!
  String.build do |io|
    io << "profile_alpinevmimage() {\n"
    io << "  profile_virt\n"
    io << "  image_name=\"alpine-custom\"\n"
    io << "  output_filename=\"#{iso.filename}\"\n"
    io << "  apks=\"$apks #{packages.join(" ")}\"\n"
    io << "  apkovl=\"genapkovl-alpinevmimage.sh\"\n"
    io << "  hostname=\"alpine\"\n"
    io << "}\n"
  end
end
