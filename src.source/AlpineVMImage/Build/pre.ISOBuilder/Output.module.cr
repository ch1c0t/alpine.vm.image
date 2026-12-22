private def verify_output(output : String) : Nil
  filename = @config.iso.not_nil!.filename
  path = File.join(output, filename)
  unless File.file?(path) && File.size(path) > 0
    raise Exception.new("mkimage did not create an ISO at #{path}")
  end
  @log.puts("ISO created: #{path}")
end
