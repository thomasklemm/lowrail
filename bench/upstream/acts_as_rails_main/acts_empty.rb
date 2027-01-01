$VERBOSE = nil
require "database_helper"; require "models"
{ mixed: -> { Pen.where([:id, :color] => [], name: "Pilot").count }, alone: -> { Pen.where([:id, :color] => []).count } }.each { |k, f| puts "#{k}: #{begin; f.call; rescue Exception => e; "#{e.class} #{e.message.lines.first.strip[0, 70]}"; end}" }
