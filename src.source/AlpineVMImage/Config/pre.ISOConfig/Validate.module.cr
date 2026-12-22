def validate! : Nil
  raise ArgumentError.new("ISO output directory is empty") if
    output_dir.strip.empty?
  raise ArgumentError.new("invalid ISO filename") unless
    filename.matches?(/\A[A-Za-z0-9_.-]+\.iso\z/)
  raise ArgumentError.new("only the virt profile is supported") unless
    profile == "virt"
  raise ArgumentError.new("invalid ISO runtime") unless
    runtime.matches?(/\A(auto|native|docker)\z/)
  raise ArgumentError.new("invalid Alpine release tag") unless
    tag.matches?(/\Av?[A-Za-z0-9._-]+\z/)
  raise ArgumentError.new("invalid aports branch") unless
    aports_branch.matches?(/\A[A-Za-z0-9._-]+\z/)
  raise ArgumentError.new("invalid aports repository") unless
    aports_repository.matches?(/\Ahttps:\/\/[A-Za-z0-9._:\/-]+\z/)
  raise ArgumentError.new("invalid container image") unless
    container_image.matches?(/\A[A-Za-z0-9][A-Za-z0-9._\/:@-]*\z/)
end
