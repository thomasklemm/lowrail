# frozen_string_literal: true
v = "é".dup.force_encoding("US-ASCII")
a = +""; a << " id=\""; a << v; a << "\""
main = "<#{"input"}#{a}#{" />"}"
head = +"<#{"input"}"; head << " id=\""; head << v; head << "\""; head << " />"
p [a.encoding, main.encoding, main.valid_encoding?, head.encoding, head.valid_encoding?]
l1 = "é".encode("ISO-8859-1")
a = +""; a << " id=\""; a << l1; a << "\""
p ["<#{"input"}#{a}#{" />"}".encoding]
