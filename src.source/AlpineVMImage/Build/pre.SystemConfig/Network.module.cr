private def network
  path = File.join(@root, "etc/network")
  FileUtils.mkdir_p(path)
  text = "auto eth0\niface eth0 inet dhcp\n"
  File.write(File.join(path, "interfaces"), text)
end
