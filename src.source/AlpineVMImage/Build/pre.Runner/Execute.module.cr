private def build(nbd)
  mounts : Mounts? = nil
  begin
    layout = Layout.new(nbd.device, @config, @log)
    mounts = Mounts.new(layout, @run_dir, @log)
    Installer.new(@config, mounts, @log).run
  ensure
    mounts.try(&.close(@log))
    nbd.close(@log)
  end
end
