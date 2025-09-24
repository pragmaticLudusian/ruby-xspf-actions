# TODO take .xspf file, extract its contents and export to a new file with id + links
# TODO optionally, download them all into a new folder

require "nokogiri"

filename = ARGV[0]
unless filename
  puts "No file(s) selected" # print to string
  exit(2)
end
unless /\.xspf$/ =~ filename
  filename += ".xspf"
end
begin # try catching for file not found exception
  doc = File.open(filename) { |f| Nokogiri::XML(f) }
rescue Errno::ENOENT
  puts "File(s) not found"
  exit(2)
else
  doc.remove_namespaces! # w/out it would work on pure XML documents, which the XSPF file isn't and therefore treats it as an HTML doc
end

regex_mod_author = /^modarchive:\/Author\/(?<author>.+)\/(?<filename>.+)\?/
regex_mod_genre = /^modarchive:\/Genre\/(?<genre>.+)\/(?<filename>.+)\?/
regex_amp = /^amp:\/Handle\/.+\/(.*)\/(.*)\?/

doc.xpath("//track").each do |track|
  location = track.at_xpath("location").text
  if /^modarchive:/ =~ location
    match_data = nil
    if /Author/ =~ location
      match_data = location.match(regex_mod_author)
      p match_data[:author]
    elsif /Genre/ =~ location
      match_data = location.match(regex_mod_genre)
    end
  end
  # if /^amp:/ =~ location
  #   match_data = regex_amp.match(location).to_a
  #   p match_data
  # end
end
