private def selected_runtime : String
  runtime = @config.iso.not_nil!.runtime
  return runtime unless runtime == "auto"
  File.file?("/etc/alpine-release") ? "native" : "docker"
end
