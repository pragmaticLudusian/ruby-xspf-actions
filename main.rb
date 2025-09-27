# TODO take .xspf file, extract its contents and export to a new file with id + links
# TODO optionally, download them all into a new folder

require "nokogiri" # install
require "cgi"
require "open-uri"
def OpenURI.redirectable?(uri1, uri2)
  return true # method override to allow redirection from https -> https in amp's case
end
require "net/http" # install (net/ping is dependent on win32-security, which itself isn't x-platform)

filename = ARGV[0]
unless filename
  puts "No file(s) selected"
  exit(2)
end
filename += ".xspf" unless /\.xspf$/ =~ filename
begin # try catching for file not found exception
  doc = File.open(filename) { |f| Nokogiri::XML(f) }
rescue Errno::ENOENT
  puts "File(s) not found"
  exit(2)
rescue # fallback for uncaught exceptions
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

urls = %w[modarchive.org amp.dascene.net] # array of string literals
urls.each do |url|
  print "Checking connection to #{url}..."
  http = Net::HTTP.new(url) # since it's HTTP it defaults to :80 but then redirects to https
  begin # catching for connection errors
    res = http.request_head("/")
    raise Socket::ResolutionError unless res.code.to_i == 200 || 301 # proceed if OK or Moved
  rescue Socket::ResolutionError
    puts "\nConnection failed to #{url}!"
    exit(2)
  rescue
    puts "\nGeneral error connecting to the Internet!"
    exit(1)
  end
  puts " passed!"
end
print "Creating download directory..."
FileUtils.mkdir "downloads" # unless File.directory?("downloads")
puts " done!"

print "Reading playlist #{filename}..."
total_tracks = 0
doc.xpath("//track").each_with_index do |track, i| # i cannot be reassigned
  total_tracks=i+1
end
print "Finished!\nFound #{total_tracks} tracks. "
puts total_tracks ? "Beginning extraction..." : "Nothing to do."
exit(0) unless total_tracks

def download_track(file, folder, url)
  file = CGI.unescapeURIComponent(file)
  folder = CGI.unescapeURIComponent(folder)
  FileUtils.mkdir "downloads/#{folder}" unless File.directory?("downloads/#{folder}")
  download = URI.open(url)
  if File.exist?("./downloads/#{folder}/#{file}")
    puts " already exists!"
  else
    IO.copy_stream(download, "./downloads/#{folder}/#{file}")
    puts " #{folder}/#{file}"
  end
end

doc.xpath("//track").each_with_index do |track, i|
  i+=1 # start index from 1
  print "Extracting track #{i.to_s.rjust(total_tracks.to_s.length)} of #{total_tracks}..."
  location = track.at_xpath("location").text
  track_data = nil # prep for multiple regex checks
  if /^modarchive:/ =~ location
    # separate sources demand different regex patterns,
    # hence the discrepancy in capture group names for most
    if /Author/ =~ location
      track_data = location.match(regex_mod_author)
      folder = track_data[:author]
    elsif /Genre/ =~ location
      track_data = location.match(regex_mod_genre)
      folder = track_data[:genre]
    elsif /Random/ =~ location
      track_data = location.match(regex_mod_random)
      folder = "Random"
    end
    id = track_data[:id] # keep it as a string
    filename = track_data[:filename]
    download_track(filename, folder, "https://api.modarchive.org/downloads.php?moduleid=#{id}")
  elsif /^amp:/ =~ location
    # nokogiri's at_xpath(")title") doesn't support the nil fallback w/out throwing an exception;
    # hopefully it's included in location
    track_data = location.match(regex_amp)
    id = track_data[:id] # keep it as a string
    title = track_data[:title]
    handle = track_data[:handle]
    download_track("#{title}.gz", handle, "https://amp.dascene.net/downmod.php?index=#{id}")
  end
end
puts "Extraction complete!"