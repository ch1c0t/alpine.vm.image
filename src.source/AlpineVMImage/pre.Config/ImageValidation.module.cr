private def validate_image! : Nil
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
  validate_architecture!
end

private def validate_architecture! : Nil
  raise ArgumentError.new("unsupported architecture") unless
    %w(x86_64 aarch64).includes?(alpine.arch)
  raise ArgumentError.new("invalid kernel") unless
    %w(virt lts).includes?(alpine.kernel)
end
