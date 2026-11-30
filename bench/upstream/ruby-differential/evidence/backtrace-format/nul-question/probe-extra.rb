# Extra label and no-terminator cases (see probe.rb for the main matrix).
def t(name)
  puts "#{name} => #{yield.inspect}"
rescue Exception => e
  puts "#{name} !! #{e.class}: #{e.message.inspect}"
end
m = Module.new
m.set_temporary_name("fake\0mod")
m.const_set(:K, Class.new { def k = caller(0, 1)[0]; def self.s = caller(0, 1)[0] })
t("nested under NUL temp name: name") { m::K.name }
t("nested under NUL temp name: instance method label") { m::K.new.k }
t("nested under NUL temp name: singleton method label") { m::K.s }
Object.const_set(:PermFromTemp, m)
t("temp-named module made permanent: name") { PermFromTemp.name }
t("then nested class name") { PermFromTemp::K.name }
t("then label") { PermFromTemp::K.new.k }
s = "xxsub.rbyy"
t("eval file = middle substring") { eval("caller(0, 1)[0]", nil, s[2, 6]) }
t("eval file = tail substring") { eval("caller(0, 1)[0]", nil, s[2..]) }
t("Location#path with NUL is returned as is") { eval("caller_locations(0, 1)[0].path", nil, "a\0b.rb") }
t("Location#absolute_path with NUL") { eval("caller_locations(0, 1)[0].absolute_path", nil, "/a\0b.rb") }
