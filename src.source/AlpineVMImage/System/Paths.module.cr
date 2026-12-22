def self.expand(path : String) : String
  home = ENV["HOME"]? || "."
  File.expand_path(path.sub(/^~/, home))
end
