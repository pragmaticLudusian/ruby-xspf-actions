# TODO take .xspf file, extract its contents and export to a new file with id + links
# TODO optionally, download them all into a new folder

require "nokogiri"

filename = ARGV[0]
unless filename
  puts "No file(s) selected"
  exit(2)
end
unless /\.xspf$/ =~ filename
  filename += ".xspf"
end
begin
  doc = File.open(filename) { |f| Nokogiri::XML(f) }
rescue Errno::ENOENT
  puts "File(s) not found"
  exit(2)
else
  doc.remove_namespaces! # w/out it would work on pure XML documents, which the XSPF file isn't and therefore treats it as an HTML doc
end

doc.xpath("//track").each do |track|
  puts track
end