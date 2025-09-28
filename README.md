# ruby-xspf-actions for ZXTune
A script written in Ruby 3.4.6 that helps extract **XML Shareable Playlist Format files** (`.xspf`) into a local downloaded folder.

## Dependencies
- [nokogiri](https://nokogiri.org/index.html) &ge;1.18.10
- [net-ping](https://rubygems.org/gems/net-ping) &ge;2.0.8

## Usage
Run in a command line:
```shell
ruby web-downloader.rb <file>
```
Where `<file>` is the `.xspf` playlist file (extension is optional)

While the script is running, it would create a `downloads` folder in the same directory as the script, where the modules are separated into each folder by handle/genre/etc.

## Features
- Extract from a playlist into a local directory tree through the web
- Supports [modarchive.org](https://modarchive.org) and [amp.dascene.net](https://amp.dascene.net)
- (planned) create `.xspf` file from local dirtree
