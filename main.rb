# TODO take .xspf file, extract its contents and export to a new file with id + links
# TODO optionally, download them all into a new folder

require "nokogiri" # install
require "cgi"
require "open-uri"
require "net/http" # install (net/ping is dependent on win32/security, which itself isn't x-platform)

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
rescue
  puts "General error reading file(s)"
  exit(1)
else
  doc.remove_namespaces! # w/out it would work on pure XML documents,
  # which the XSPF file isn't and therefore treats it as an HTML doc
end

regex_mod_author = /^modarchive:\/Author\/(?<author>.+)\/(?<filename>.+)\?.*track=(?<id>\d+)/
regex_mod_genre = /^modarchive:\/Genre\/(?<genre>.+)\/(?<filename>.+)\?.*track=(?<id>\d+)/
regex_mod_random = /^modarchive:\/Random\/(?<filename>.+)\?.*track=(?<id>\d+)/
regex_amp = /^amp:\/Handle\/.+\/(?<handle>.+)\/(?<title>.+)\?.*track=(?<id>\d+)/

puts "Checking connection to modarchive.org"
http = Net::HTTP.new("modarchive.org",80)
begin # catching for connection errors
  res = http.request_head("/index.php")
rescue Socket::ResolutionError
  puts "Connection failed"
  exit(2)
rescue
  puts "General error connecting to server"
  exit(1)
else
  p res.code # "200"
  puts "Creating download directory"
  FileUtils.mkdir "downloads" unless File.directory?("downloads")
end

doc.xpath("//track").each_with_index do |track, i=1|
  location = track.at_xpath("location").text
  track_data = nil # prep for multiple regex checks
  if /^modarchive:/ =~ location
    # separate sources demand different regex patterns,
    # hence the discrepancy in capture group names for most
    if /Author/ =~ location
      track_data = location.match(regex_mod_author)
      author = track_data[:author]
      filename = track_data[:filename]
      id = track_data[:id] # keep it as a string
      FileUtils.mkdir "downloads/#{author}" unless File.directory?("downloads/#{author}")
      download = URI.open("https://api.modarchive.org/downloads.php?moduleid=#{id}")
      IO.copy_stream(download, "./downloads/#{author}/#{filename}")
    elsif /Genre/ =~ location
      track_data = location.match(regex_mod_genre)
    elsif /Random/ =~ location
      track_data = location.match(regex_mod_random)
    end
  elsif /^amp:/ =~ location
    # nokogiri's at_xpath(")title") doesn't support the nil fallback w/out throwing an exception;
    # hopefully it's included in location
    track_data = location.match(regex_amp)
    filename = track_data[:title]
  end
  p track_data
  fileid = track_data[:id]
  filename = CGI.unescapeURIComponent(filename) # e.g. %20 into " "
end