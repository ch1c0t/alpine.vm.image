include YAML::Serializable

property path : String = "alpine.qcow2"
property format : String = "qcow2"
property size : String = "2G"
property rootfs : String = "ext4"
property boot_mode : String = "BIOS"
property partition : Bool = false
property overwrite : Bool = false

def initialize
  @path = "alpine.qcow2"
  @format = "qcow2"
  @size = "2G"
  @rootfs = "ext4"
  @boot_mode = "BIOS"
  @partition = false
  @overwrite = false
end
