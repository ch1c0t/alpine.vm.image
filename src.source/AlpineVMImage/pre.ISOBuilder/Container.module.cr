private def run_container(output : String) : Nil
  iso = @config.iso.not_nil!
  args = ["run", "--rm", "--volume", "#{@run_dir}:/workspace"]
  args += ["--volume", "#{output}:/output", "--workdir", "/workspace"]
  args += [iso.container_image, "sh", "/workspace/build.sh"]
  Host::Command.run!("docker", args, @log)
end

private def write_build_script : Nil
  path = File.join(@run_dir, "build.sh")
  File.write(path, build_script)
  File.chmod(path, 0o755)
end
