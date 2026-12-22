require "file_utils"
require "json"
require "process"
require "yaml"
require "yaml/serialization"

module AlpineVMImage
  VERSION = "0.1.0"

  module Build
  
    class Boot
      module BIOS
        private def serial_console(data)
          data = data.gsub(/^#?\s*default_kernel_opts=.*/) do |line|
            options = line.split("=", 2)[1].strip
            options = options.gsub(/\A["']|["']\z/, "")
            values = options.split.reject { |value| value == "quiet" }
            values.concat(["console=tty0", "console=ttyS0,115200"])
            "default_kernel_opts=\"#{values.uniq.join(" ")}\""
          end
          data = data.gsub(/^#?\s*serial_port=.*/, "serial_port=0")
          data.gsub(/^#?\s*serial_baud=.*/, "serial_baud=115200")
        end

        private def bios
          path = File.join(@root, "etc/update-extlinux.conf")
          data = File.read(path)
          data = data.gsub(/^#?\s*root=.*/, "root=UUID=#{@uuid}")
          data = data.gsub(/^#?\s*default=.*/,
            "default=#{@config.alpine.kernel}")
          File.write(path, serial_console(data))
          Host::Command.run!("chroot",
            [@root, "extlinux", "--install", "/boot"], @log)
          Host::Command.run!("chroot", [@root, "update-extlinux"], @log)
        end
      end
    
      module Initfs
        private def initfs
          path = File.join(@root, "etc/mkinitfs/mkinitfs.conf")
          data = File.read(path)
          features = (["base", @config.image.rootfs] +
            @config.alpine.initfs_features).uniq.join(" ")
          data = data.gsub(/^#?\s*features=.*/, "features=\"#{features}\"")
          File.write(path, data)
        end
      end
    
      module UEFI
        private def uefi
          path = File.join(@root, "boot/startup.nsh")
          kernel = "vmlinuz-#{@config.alpine.kernel}"
          initrd = "initramfs-#{@config.alpine.kernel}"
          text = "#{kernel} initrd=#{initrd} root=UUID=#{@uuid} "
          text += "rootfstype=#{@config.image.rootfs} "
          text += "modules=#{@config.alpine.initfs_features.join(",")} "
          text += "console=tty0 console=ttyS0,115200\n"
          File.write(path, text)
          shell = File.join(@root, "usr/share/edk2-shell/Shell.efi")
          name = @config.alpine.arch == "aarch64" ?
            "BOOTAA64.EFI" : "BOOTX64.EFI"
          loader = File.join(@root, "boot/EFI/BOOT", name)
          FileUtils.mkdir_p(File.dirname(loader))
          FileUtils.cp(shell, loader)
        end
      end
    
      include Initfs
      include BIOS
      include UEFI
      
      def initialize(config : Config, root : String, uuid : String,
                     device : String, log : IO)
        @config = config
        @root = root
        @uuid = uuid
        @device = device
        @log = log
      end
      
      def run
        initfs
        @config.image.boot_mode == "BIOS" ? bios : uefi
      end
    end
  
    class ImageFile
      getter path : String
      
      def initialize(config : Config, log : IO)
        @path = File.expand_path(config.image.path)
        FileUtils.mkdir_p(File.dirname(@path))
        if File.exists?(@path) && !config.image.overwrite
          raise Exception.new("Image already exists: #{@path}")
        end
        File.delete(@path) if File.exists?(@path)
        args = ["create", "-f", config.image.format]
        args += [@path, config.image.size]
        Host::Command.run!("qemu-img", args, log)
      end
    end
  
    class Installer
      module Configure
        private def configure
          Boot.new(@config, @root, @uuid, @log).run
          SystemConfig.new(@config, @root, @uuid).write
        end
      end
    
      module Packages
        private def apk_add(packages)
          args = ["--no-progress", "add", "--root", @root]
          args += ["--arch", @config.alpine.arch]
          Host::Command.run!(@config.apk, args + packages, @log)
        end
        
        private def packages
          apk_add(["--initdb", "--update-cache", "alpine-base"])
          apk_add(["linux-#{@config.alpine.kernel}", "mkinitfs"])
          apk_add(["e2fsprogs"]) if @config.image.rootfs == "ext4"
          apk_add(["dosfstools"]) if @config.image.boot_mode == "UEFI"
          apk_add(["syslinux"]) if @config.image.boot_mode == "BIOS"
          apk_add(@config.alpine.packages) unless @config.alpine.packages.empty?
        end
      end
    
      module Repositories
        private def repositories
          dir = File.join(@root, "etc/apk")
          keys = File.join(dir, "keys")
          FileUtils.mkdir_p(keys)
          source = Host::Paths.expand(@config.keys_dir)
          files = Dir.glob(File.join(source, "*"))
          if files.empty?
            raise Exception.new("No APK keys in #{source}")
          end
          files.each { |key| FileUtils.cp(key, keys) }
          path = File.join(dir, "repositories")
          if source = @config.alpine.repositories_file
            FileUtils.cp(source, path)
          else
            base = "#{@config.alpine.mirror}/#{@config.alpine.branch}"
            text = "#{base}/main\n"
            text += "#{base}/community\n"
            File.write(path, text)
          end
        end
      end
    
      module VirtualMounts
        private def virtual_mounts
          %w(proc dev sys).each do |name|
            target = File.join(@root, name)
            FileUtils.mkdir_p(target)
            source = name == "proc" ? "none" : "/#{name}"
            args = name == "proc" ? ["-t", "proc", source, target] :
              ["--bind", source, target]
            Host::Command.run!("mount", args, @log)
            @virtual_mounted << target
          end
          FileUtils.cp("/etc/resolv.conf", File.join(@root, "etc/resolv.conf"))
        end
        
        private def unmount_virtual
          @virtual_mounted.reverse_each do |path|
            Host::Command.run!("umount", [path], @log)
          end
        end
      end
    
      include Repositories
      include VirtualMounts
      include Packages
      include Configure
      
      def initialize(config : Config, mounts : Mounts, log : IO)
        @config = config
        @root = mounts.root
        @uuid = mounts.root_uuid
        @log = log
        @virtual_mounted = [] of String
      end
      
      def run
        repositories
        @virtual_mounted.clear
        begin
          virtual_mounts
          packages
          configure
        ensure
          unmount_virtual
        end
      end
    end
  
    class Layout
      module Format
        private def format(config, log)
          if boot_device = @boot_device
            args = ["-F32", "-n", "EFI", boot_device]
            Host::Command.run!("mkfs.fat", args, log)
          end
          args = config.image.rootfs == "ext4" ?
            ["-O", "^64bit", "-E", "nodiscard"] : ["-K"]
          args += ["-L", "root", @root_device]
          Host::Command.run!("mkfs.#{config.image.rootfs}", args, log)
        end
      end
    
      module Partition
        private def partition(device, config, log)
          return unless config.image.boot_mode == "UEFI"
          table = "label: gpt\n"
          table += "name=efi,type=U,size=128M,bootable\n"
          table += "name=system,type=L\n"
          Host::Command.run!("sfdisk", [device], log, table)
          boot = "#{device}p1"
          root = "#{device}p2"
          @boot_device = boot
          @root_device = root
          sleep 1.seconds
          unless File.exists?(boot) && File.exists?(root)
            raise Exception.new("Partition nodes are missing")
          end
        end
      end
    
      getter root_device : String
      getter boot_device : String?
      include Partition
      include Format
      
      def initialize(device : String, config : Config, log : IO)
        @root_device = device
        @boot_device = nil
        partition(device, config, log)
        format(config, log)
      end
    end
  
    class Mounts
      module BootMount
        private def mount_boot(layout, log)
          return unless device = layout.boot_device
          path = File.join(@root, "boot")
          FileUtils.mkdir_p(path)
          Host::Command.run!("mount", [device, path], log)
          @boot = path
        end
      end
    
      module Close
        def close(log)
          if path = @boot
            Host::Command.run!("umount", [path], log)
          end
          Host::Command.run!("umount", [@root], log)
        end
      end
    
      getter root : String
      getter root_uuid : String
      getter boot : String?
      include BootMount
      include Close
      
      def initialize(layout : Layout, dir : String, log : IO)
        @root = File.join(dir, "root")
        @boot = nil
        FileUtils.mkdir_p(@root)
        Host::Command.run!("mount", [layout.root_device, @root], log)
        args = ["-s", "UUID", "-o", "value", layout.root_device]
        @root_uuid = Host::Command.capture!("blkid", args)
        mount_boot(layout, log)
      end
    end
  
    class NBD
      module Find
        private def find_free(log : IO) : String
          find = -> {
            0.upto(15).find do |index|
              path = "/dev/nbd#{index}"
              next false unless File.exists?(path)
              buffer = IO::Memory.new
              status = Process.run(
                "blockdev", ["--getsize64", path], output: buffer
              )
              status.success? && buffer.to_s.strip == "0"
            end
          }
          index = find.call
          unless index
            Host::Command.run!("modprobe", ["nbd", "max_part=16"], log)
            sleep 1.seconds
            index = find.call
          end
          raise Exception.new("No free NBD device") unless index
          "/dev/nbd#{index}"
        end
      end
    
      getter device : String
      include Find
      
      def initialize(image : ImageFile, format : String, log : IO)
        @device = find_free(log)
        args = ["--connect=#{@device}", "--cache=writeback"]
        args += ["--format=#{format}", image.path]
        Host::Command.run!("qemu-nbd", args, log)
        sleep 1.seconds
      end
      
      def close(log : IO)
        Host::Command.run!("qemu-nbd", ["--disconnect", @device], log)
      end
    end
  
    class Runner
      module Execute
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
      end
    
      include Execute
      
      def initialize(config : Config, run_dir : String, log : IO)
        @config = config
        @run_dir = run_dir
        @log = log
      end
      
      def run
        image = ImageFile.new(@config, @log)
        nbd = NBD.new(image, @config.image.format, @log)
        build(nbd)
      end
    end
  
    class SystemConfig
      module Fstab
        private def fstab
          text = "UUID=#{@uuid} / #{@config.image.rootfs} relatime 0 1\n"
          if @config.image.boot_mode == "UEFI"
            text += "LABEL=EFI /boot vfat rw,relatime 0 2\n"
          end
          File.write(File.join(@root, "etc/fstab"), text)
        end
      end
    
      module Network
        private def network
          path = File.join(@root, "etc/network")
          FileUtils.mkdir_p(path)
          text = "auto eth0\niface eth0 inet dhcp\n"
          File.write(File.join(path, "interfaces"), text)
        end
      end
    
      module Services
        private def services
          %w(sysinit boot shutdown).each do |name|
            FileUtils.mkdir_p(File.join(@root, "etc/runlevels", name))
          end
          add("sysinit", %w(devfs dmesg mdev hwdrivers))
          add("boot", %w(modules hwclock swap hostname sysctl bootmisc syslog))
          add("shutdown", %w(killprocs savecache mount-ro))
          seed = File.join(@root, "etc/init.d/seedrng")
          add("boot", %w(seedrng)) if File.exists?(seed)
          enable_configured_services
        end
        
        private def add(level, names)
          names.each do |name|
            init = File.join(@root, "etc/init.d", name)
            next unless File.exists?(init)
            link = File.join(@root, "etc/runlevels", level, name)
            File.symlink("/etc/init.d/#{name}", link) unless File.exists?(link)
          end
        end
      end
    
      module ConfiguredServices
        private def enable_configured_services
          @config.alpine.services.each do |level, names|
            enable(level, names)
          end
          enable("boot", ["consolefont"]) if @config.alpine.console_font
        end

        private def enable(level, names)
          names.each do |name|
            init = File.join(@root, "etc/init.d", name)
            raise Exception.new("OpenRC service is missing: #{name}") unless
              File.file?(init)
            link = File.join(@root, "etc/runlevels", level, name)
            FileUtils.mkdir_p(File.dirname(link))
            File.symlink("/etc/init.d/#{name}", link) unless
              File.symlink?(link) || File.exists?(link)
          end
        end
      end

      module ConsoleFont
        private def console_font
          return unless font = @config.alpine.console_font
          source = File.join(@root,
            "usr/share/consolefonts/#{font}.psf.gz")
          raise Exception.new("Console font is missing: #{source}") unless
            File.file?(source)
          config = File.join(@root, "etc/conf.d/consolefont")
          FileUtils.mkdir_p(File.dirname(config))
          File.write(config, "consolefont=\"#{font}\"\n")
        end
      end
      module GuestAgent
        private def guest_agent
          return unless @config.alpine.services.values.any? do |names|
            names.includes?("qemu-guest-agent")
          end
          modules = File.join(@root, "etc/modules")
          FileUtils.mkdir_p(File.dirname(modules))
          text = File.file?(modules) ? File.read(modules) : ""
          unless text.lines.any? { |line| line.strip == "virtio_console" }
            File.open(modules, "a") { |file| file.puts("virtio_console") }
          end
          config = File.join(@root, "etc/conf.d/qemu-guest-agent")
          FileUtils.mkdir_p(File.dirname(config))
          File.write(config, <<-CONFIG)
GA_METHOD="virtio-serial"
GA_PATH="$(for name in /sys/class/virtio-ports/*/name; do
  [ -r "$name" ] || continue
  [ "$(cat "$name")" = "org.qemu.guest_agent.0" ] || continue
  dir=${name%/name}
  printf '/dev/%s\n' "${dir##*/}"
  break
done)"
CONFIG
        end
      end

      include Fstab
      include Network
      include Services
      include ConfiguredServices
      include ConsoleFont
      include GuestAgent
      
      def initialize(config : Config, root : String, uuid : String)
        @config = config
        @root = root
        @uuid = uuid
      end
      
      def write
        fstab
        network
        console_font
        guest_agent
        services
      end
    end
  end

  class CLI
    def self.run(args : Array(String) = ARGV.dup)
      unless args.size == 1
        STDERR.puts "Usage: alpine.vm.image config.yml"
        exit 1
      end
      config = Config.from_yaml(File.read(args[0]))
      config.validate!
      run_dir = AlpineVMImage::Host::RunDirectory.new(config.state_dir)
      FileUtils.cp(args[0], File.join(run_dir.path, "config.yml"))
      log_path = File.join(run_dir.path, "build.log")
      File.open(log_path, "w") do |log|
        Build::Runner.new(config, run_dir.path, log).run
      end
      File.write(File.join(run_dir.path, "report.json"),
        "{\"status\":\"success\"}\n")
      puts run_dir.path
    rescue ex
      STDERR.puts "alpine.vm.image: #{ex.message}"
      exit 1
    end
  end

  class Config
    module Validate
      def validate!
        raise ArgumentError.new("image path is empty") if
          image.path.strip.empty?
        raise ArgumentError.new("invalid image format") unless
          %w(raw qcow2 vmdk).includes?(image.format)
        raise ArgumentError.new("invalid root filesystem") unless
          %w(ext4 btrfs xfs).includes?(image.rootfs)
        raise ArgumentError.new("invalid boot mode") unless
          %w(BIOS UEFI).includes?(image.boot_mode)
        raise ArgumentError.new("BIOS requires x86_64") if
          image.boot_mode == "BIOS" && alpine.arch != "x86_64"
        raise ArgumentError.new("unsupported architecture") unless
          %w(x86_64 aarch64).includes?(alpine.arch)
        raise ArgumentError.new("invalid kernel") unless
          %w(virt lts).includes?(alpine.kernel)
        raise ArgumentError.new("APK command is empty") if apk.strip.empty?
        raise ArgumentError.new("invalid package name") if
          alpine.packages.any? { |name| name.strip.empty? }
        invalid_services = alpine.services.any? do |level, names|
          !level.matches?(/\A[a-zA-Z0-9_-]+\z/) ||
            names.any? { |name| !name.matches?(/\A[a-zA-Z0-9_-]+\z/) }
        end
        raise ArgumentError.new("invalid OpenRC services") if
          invalid_services
        if font = alpine.console_font
          raise ArgumentError.new("invalid console font") unless
            font.matches?(/\A[a-zA-Z0-9_-]+\z/)
        end
        self
      end
    end
  
    include YAML::Serializable
    include Validate
    
    property image : ImageConfig = ImageConfig.new
    property alpine : AlpineConfig = AlpineConfig.new
    property apk : String = "apk"
    property keys_dir : String = "/etc/apk/keys"
    property state_dir : String = "~/.local/state/alpine.vm.image/runs"
    
    def initialize
      @image = ImageConfig.new
      @alpine = AlpineConfig.new
      @apk = "apk"
      @keys_dir = "/etc/apk/keys"
      @state_dir = "~/.local/state/alpine.vm.image/runs"
    end
  
    class AlpineConfig
      include YAML::Serializable
      
      property arch : String = "x86_64"
      property branch : String = "latest-stable"
      property mirror : String = "https://dl-cdn.alpinelinux.org/alpine"
      property kernel : String = "virt"
      property packages : Array(String) = [] of String
      property services : Hash(String, Array(String)) =
        {} of String => Array(String)
      property console_font : String? = nil
      property initfs_features : Array(String) = ["kms", "scsi", "virtio"]
      property repositories_file : String? = nil
      
      def initialize
        @arch = "x86_64"
        @branch = "latest-stable"
        @mirror = "https://dl-cdn.alpinelinux.org/alpine"
        @kernel = "virt"
        @packages = [] of String
        @services = {} of String => Array(String)
        @console_font = nil
        @initfs_features = ["kms", "scsi", "virtio"]
        @repositories_file = nil
      end
    end
  
    class ImageConfig
      include YAML::Serializable
      
      property path : String = "alpine.qcow2"
      property format : String = "qcow2"
      property size : String = "2G"
      property rootfs : String = "ext4"
      property boot_mode : String = "BIOS"
      property overwrite : Bool = false
      
      def initialize
        @path = "alpine.qcow2"
        @format = "qcow2"
        @size = "2G"
        @rootfs = "ext4"
        @boot_mode = "BIOS"
        @overwrite = false
      end
    end
  end

  module Host
  
    module Command
      def self.run!(name, args, log : IO, input : String? = nil)
        status = if input
          Process.run(name, args, input: IO::Memory.new(input),
            output: log, error: log)
        else
          Process.run(name, args, output: log, error: log)
        end
        unless status.success?
          raise Exception.new("#{name} exited with #{status.exit_code}")
        end
      end
      
      def self.capture!(name, args) : String
        output = IO::Memory.new
        status = Process.run(name, args, output: output, error: STDERR)
        unless status.success?
          raise Exception.new("#{name} exited with #{status.exit_code}")
        end
        output.to_s.strip
      end
    end
  
    module Paths
      def self.expand(path : String) : String
        home = ENV["HOME"]? || "."
        File.expand_path(path.sub(/^~/, home))
      end
    end
  
    class RunDirectory
      getter path : String
      
      def initialize(base : String)
        root = Paths.expand(base)
        FileUtils.mkdir_p(root)
        stamp = Time.utc.to_s("%Y%m%d-%H%M%S")
        @path = File.join(root, "#{stamp}-#{Process.pid}")
        suffix = 0
        while Dir.exists?(@path)
          suffix += 1
          @path = File.join(root, "#{stamp}-#{Process.pid}-#{suffix}")
        end
        Dir.mkdir(@path)
      end
    end
  end
end