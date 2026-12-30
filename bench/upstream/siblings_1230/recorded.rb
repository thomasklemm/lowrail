# Two finds that were recorded, not built: a copied reloaders list, and opening an unlinked upload again.
require "logger"; require "rails"; require "action_controller/railtie"; require "tempfile"
puts "Rails #{Rails.version}"
list = Class.new(Rails::Application).instance.reloaders
copy = list.dup; copy << Object.new
puts "reloaders.dup then <<: #{list.class}, original has #{list.to_a.size}, copy has #{copy.to_a.size}"
file = Tempfile.new("upload"); file.write("hello"); file.rewind
upload = ActionDispatch::Http::UploadedFile.new(tempfile: file, filename: "a.txt"); file.unlink
puts "unlinked upload: read #{upload.read.inspect}, open: #{begin upload.open.class; rescue => e; "#{e.class} #{e.message}"; end}"
