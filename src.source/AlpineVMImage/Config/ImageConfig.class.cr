class ImageConfig
  include YAML::Serializable

  property path : String = "alpine.qcow2"
  property format : String = "qcow2"
  property size : String = "2G"
  property rootfs : String = "ext4"
  property boot_mode : String = "BIOS"
  property overwrite : Bool = false
end
