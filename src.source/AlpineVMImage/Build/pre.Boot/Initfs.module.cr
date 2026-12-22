private def initfs
  path = File.join(@root, "etc/mkinitfs/mkinitfs.conf")
  data = File.read(path)
  features = (["base", @config.image.rootfs] +
    @config.alpine.initfs_features).uniq.join(" ")
  data = data.gsub(/^#?\s*features=.*/, "features=\"#{features}\"")
  File.write(path, data)
end
