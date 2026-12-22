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
