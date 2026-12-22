private def repository_arguments : String
  base = "#{@config.alpine.mirror}/#{@config.alpine.branch}"
  "--repository '#{base}/main' --repository '#{base}/community'"
end
