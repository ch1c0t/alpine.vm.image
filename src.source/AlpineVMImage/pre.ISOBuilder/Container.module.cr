private def run_container(output : String) : Nil
  iso = @config.iso.not_nil!
  args = ["run", "--rm", "--volume", "#{@run_dir}:/workspace"]
  args += ["--volume", "#{output}:/output", "--workdir", "/workspace"]
  args += [iso.container_image, "sh", "/workspace/build.sh"]
  args += ["/workspace", "/output"]
  Host::Command.run!("docker", args, @log)
end
