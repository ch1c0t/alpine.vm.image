require "fileutils"
require "json"
require "securerandom"
require "socket"
require "time"
require "timeout"
require "tmpdir"
require "yaml"

module QEMUGuestAgent
  module_function

  DIAGNOSTIC_COMMANDS = %w(
    guest-get-host-name guest-get-osinfo guest-get-time
    guest-get-vcpus guest-network-get-interfaces
  )

  def qemu_command(config, image, socket, vars, serial_log, video: false)
    qemu = config.fetch("qemu")
    command = [qemu.fetch("binary"), "-machine", qemu.fetch("machine")]
    command += ["-m", qemu.fetch("memory"), "-smp", qemu.fetch("cpus").to_s]
    display = video ? ["-display", "gtk,gl=off", "-vga", "std"] :
      ["-display", "none"]
    command += display + ["-monitor", "none", "-no-reboot"]
    command += ["-serial", "file:#{serial_log}", "-boot", "order=c"]
    command += firmware_args(qemu, image, vars)
    drive = "file=#{image.fetch("path")},format=#{qemu.fetch("image_format")}"
    command += ["-drive", "#{drive},if=#{image.fetch("disk_interface")}"]
    command += ["-chardev", "socket,path=#{socket},server=on,wait=off,id=qga0"]
    command += ["-device", "virtio-serial-pci"]
    port = config.fetch("guest_agent").fetch("port")
    command + ["-device", "virtserialport,chardev=qga0,name=#{port}"]
  end

  def firmware_args(qemu, image, vars)
    return [] unless image.fetch("firmware") == "uefi"
    firmware = qemu.fetch("uefi_firmware")
    code = firmware.fetch("code")
    template = firmware.fetch("vars")
    raise "Missing UEFI firmware: #{code}" unless File.file?(code)
    raise "Missing UEFI variables: #{template}" unless File.file?(template)
    FileUtils.cp(template, vars)
    args = ["-drive", "if=pflash,format=raw,unit=0,readonly=on,file=#{code}"]
    args + ["-drive", "if=pflash,format=raw,unit=1,file=#{vars}"]
  end

  def read_sync(socket, id, timeout)
    buffer = +"".b
    synced = false
    Timeout.timeout(timeout) do
      loop do
        chunk = socket.readpartial(4096)
        unless synced
          marker = chunk.index("\xff".b)
          next unless marker
          chunk = chunk.byteslice(marker + 1, chunk.bytesize - marker - 1)
          synced = true
        end
        buffer << chunk
        newline = buffer.index("\n".b)
        next unless newline
        line = buffer.byteslice(0, newline)
        buffer = buffer.byteslice(newline + 1, buffer.bytesize - newline - 1)
        response = JSON.parse(line)
        return if response["return"] == id
      end
    end
  end

  def guest_request(socket, command, timeout)
    socket.write(JSON.generate("execute" => command) + "\n")
    Timeout.timeout(timeout) do
      loop do
        raw = socket.gets
        raise EOFError, "Guest agent closed the connection" unless raw
        response = JSON.parse(raw)
        next if response["event"]
        raise "Guest agent error: #{response["error"]}" if response["error"]
        return response.fetch("return")
      end
    end
  end

  def guest_ping(socket, agent, timeout)
    id = SecureRandom.random_number(2**62)
    socket.write("\xff".b)
    request = {"execute" => agent.fetch("sync_command"),
               "arguments" => {"id" => id}}
    socket.write(JSON.generate(request) + "\n")
    read_sync(socket, id, timeout)
    guest_request(socket, agent.fetch("command"), timeout)
  end

  def guest_diagnostics(socket, timeout)
    DIAGNOSTIC_COMMANDS.each_with_object({}) do |command, result|
      begin
        result[command] = {"return" => guest_request(socket, command, timeout)}
      rescue StandardError => error
        result[command] = {"error" => error.message}
      end
    end
  end

  def wait_for_agent(path, pid, config)
    qemu = config.fetch("qemu")
    agent = config.fetch("guest_agent")
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) +
      qemu.fetch("boot_timeout_seconds")
    last_error = nil
    while Process.clock_gettime(Process::CLOCK_MONOTONIC) < deadline
      if child = Process.waitpid2(pid, Process::WNOHANG)
        status = child.last
        detail = status.exitstatus || "signal #{status.termsig}"
        raise "QEMU exited before guest-ping succeeded (#{detail})"
      end
      begin
        return UNIXSocket.open(path) do |socket|
          socket.binmode
          guest_ping(socket, agent, qemu.fetch("response_timeout_seconds"))
          guest_diagnostics(socket, qemu.fetch("response_timeout_seconds"))
        end
      rescue Errno::ENOENT, Errno::ECONNREFUSED, Errno::ECONNRESET,
             Errno::EPIPE, EOFError, Timeout::Error, JSON::ParserError => error
        last_error = error
      end
      sleep qemu.fetch("retry_interval_seconds")
    end
    raise "guest-ping timed out: #{last_error || "no response"}"
  end

  def stop_process(pid, timeout)
    return unless pid
    Process.kill("TERM", -pid)
    Timeout.timeout(timeout) { Process.wait(pid) }
  rescue Errno::ESRCH, Errno::ECHILD
    nil
  rescue Timeout::Error
    Process.kill("KILL", -pid) rescue nil
    Process.wait(pid) rescue nil
  end

  def wait_for_display(display, pid)
    number = display.delete_prefix(":").split(".").first
    path = "/tmp/.X11-unix/X#{number}"
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 10
    loop do
      if child = Process.waitpid2(pid, Process::WNOHANG)
        raise "Xvfb exited with #{child.last.exitstatus || child.last.termsig}"
      end
      return if File.exist?(path)
      raise "Xvfb did not create #{path}" if
        Process.clock_gettime(Process::CLOCK_MONOTONIC) >= deadline
      sleep 0.1
    end
  end

  def start_video(config, paths)
    video = config.fetch("qemu").fetch("video", {})
    display = video.fetch("display", ":95")
    resolution = video.fetch("resolution", "1280x800")
    xvfb = ["Xvfb", display, "-screen", "0", "#{resolution}x24"]
    xvfb += ["-ac", "-nolisten", "tcp"]
    xvfb_pid = nil
    ffmpeg_pid = nil
    File.open(paths["xvfb_log"], "w") do |log|
      xvfb_pid = Process.spawn(*xvfb, out: log, err: log, pgroup: true)
    end
    wait_for_display(display, xvfb_pid)
    ffmpeg = ["ffmpeg", "-y", "-f", "x11grab", "-draw_mouse", "0"]
    ffmpeg += ["-video_size", resolution, "-framerate", "30"]
    ffmpeg += ["-i", "#{display}.0", "-c:v", "libx264"]
    ffmpeg += ["-preset", "ultrafast", "-pix_fmt", "yuv420p", paths["video"]]
    File.open(paths["ffmpeg_log"], "w") do |log|
      ffmpeg_pid = Process.spawn(*ffmpeg, out: log, err: log, pgroup: true)
    end
    {"display" => display, "xvfb_pid" => xvfb_pid, "ffmpeg_pid" => ffmpeg_pid}
  rescue StandardError
    stop_process(ffmpeg_pid, 5)
    stop_process(xvfb_pid, 5)
    raise
  end

  def write_diagnostics(path, diagnostics)
    File.write(path, JSON.pretty_generate(diagnostics) + "\n")
  end

  def run(args = ARGV)
    unless args.size == 2
      STDERR.puts "Usage: test-guest-agent.rb CONFIG.yml SCENARIO"
      return 2
    end
    config = YAML.safe_load_file(args[0], aliases: false)
    scenario = args[1]
    image = config.fetch("images").fetch(scenario)
    image_path = image.fetch("path")
    raise "Image not found: #{image_path}" unless File.file?(image_path)
    directory = "ci-artifacts/qemu-guest-agent/#{scenario}"
    FileUtils.mkdir_p(directory)
    paths = {
      "qemu_log" => File.join(directory, "qemu.log"),
      "serial_log" => File.join(directory, "serial.log"),
      "diagnostics" => File.join(directory, "diagnostics.json"),
      "xvfb_log" => File.join(directory, "xvfb.log"),
      "ffmpeg_log" => File.join(directory, "ffmpeg.log"),
      "video" => File.join(directory, "recording.mkv")
    }
    FileUtils.touch(paths["serial_log"])
    video_enabled = ENV["QEMU_VIDEO"] == "1"
    Dir.mktmpdir("qga-test") do |temp|
      socket = File.join(temp, "qga.sock")
      vars = File.join(temp, "OVMF_VARS.fd")
      command = qemu_command(
        config, image, socket, vars, paths["serial_log"], video: video_enabled
      )
      stat = File.stat(image_path)
      diagnostics = {
        "scenario" => scenario,
        "image" => image_path,
        "image_owner" => {"uid" => stat.uid, "gid" => stat.gid,
                          "mode" => format("%04o", stat.mode & 0o777)},
        "qemu_command" => command,
        "video_enabled" => video_enabled,
        "started_at" => Time.now.utc.iso8601,
        "status" => "running"
      }
      write_diagnostics(paths["diagnostics"], diagnostics)
      qemu_pid = nil
      video = nil
      begin
        video = start_video(config, paths) if video_enabled
        environment = video ? {"DISPLAY" => video.fetch("display")} : {}
        puts "Booting #{image_path} with QEMU"
        File.open(paths["qemu_log"], "w") do |log|
          qemu_pid = Process.spawn(
            environment, *command, out: log, err: log, pgroup: true
          )
        end
        diagnostics["guest_agent"] = wait_for_agent(socket, qemu_pid, config)
        diagnostics["status"] = "passed"
        puts "QEMU guest agent responded to guest-ping"
      rescue StandardError => error
        diagnostics["status"] = "failed"
        diagnostics["failure"] = {
          "class" => error.class.name, "message" => error.message
        }
        raise
      ensure
        stop_process(qemu_pid, config.fetch("qemu").fetch("shutdown_timeout_seconds"))
        stop_process(video&.fetch("ffmpeg_pid"), 10)
        stop_process(video&.fetch("xvfb_pid"), 5)
        diagnostics["finished_at"] = Time.now.utc.iso8601
        write_diagnostics(paths["diagnostics"], diagnostics)
      end
    end
    0
  end
end
