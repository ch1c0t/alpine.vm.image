RSpec.describe "source file size" do
  paths = %w[src.source spec].flat_map do |root|
    Dir.glob("#{root}/**/*").select { |path| File.file?(path) }
  end
  paths.each do |path|
    context path do
      lines = File.readlines(path)
      it("has fewer than 37 lines") do
        expect(lines.size).to be < 37
      end
      it("has lines shorter than 75 characters") do
        expect(lines.all? { |line| line.chomp.length < 75 }).to be true
      end
    end
  end
end
