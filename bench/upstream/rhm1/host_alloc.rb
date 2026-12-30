require "action_dispatch"; require "objspace"
def count(r, n = 1000) = (GC.disable; b = GC.stat(:total_allocated_objects); n.times { r.host }; a = GC.stat(:total_allocated_objects); GC.enable; ((a - b) / n.to_f).round(2))
{ "no port" => { "HTTP_HOST" => "www.example.com" }, "port" => { "HTTP_HOST" => "www.example.com:3000" }, "forwarded" => { "HTTP_X_FORWARDED_HOST" => "www.example.com" } }.each { |k, h| r = ActionDispatch::Request.new(h); r.host; count(r); puts "#{k}: #{count(r)} (A/A #{count(r)}) objects per repeated read" }
