include YAML::Serializable

property arch : String = "x86_64"
property branch : String = "latest-stable"
property mirror : String = "https://dl-cdn.alpinelinux.org/alpine"
property kernel : String = "virt"
property packages : Array(String) = [] of String
property initfs_features : Array(String) = ["kms", "scsi", "virtio"]
property repositories_file : String? = nil

def initialize
  @arch = "x86_64"
  @branch = "latest-stable"
  @mirror = "https://dl-cdn.alpinelinux.org/alpine"
  @kernel = "virt"
  @packages = [] of String
  @initfs_features = ["kms", "scsi", "virtio"]
  @repositories_file = nil
end
