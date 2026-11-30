set -e
for ref in b432304e 6bd22a1f 2efc77de; do
  d=/tmp/rc-$ref
  for rv in 7.0.4 8.1.0; do
    out=/tmp/rdoc-$ref-$rv; rm -rf $out
    (cd $d && mise exec ruby@4.0.9 -- ruby -e "gem 'rdoc', '$rv'; load Gem.bin_path('rdoc','rdoc')" -- -q -o $out lib >/dev/null 2>&1)
    f=$out/Rack/Utils.html
    n=$(grep -c 'id="method-[ci]-unescape"' $f || true)
    sig=$(grep -A3 'id="method-[ci]-unescape"' $f | grep -o 'unescape(s, encoding = Encoding::UTF_8)' | head -1 || true)
    prose=$(grep -c 'Unescapes a URI escaped string' $f || true)
    echo "$ref rdoc-$rv anchors=$n sig='$sig' prose=$prose"
  done
  rm -rf $d/.yardoc
  (cd $d && mise exec ruby@4.0.9 -- yard _0.9.46_ doc -q -n --no-save --no-stats lib >/dev/null 2>&1 || true)
  (cd $d && mise exec ruby@4.0.9 -- ruby -e 'require "yard"; YARD::Registry.clear; YARD.parse("lib/**/*.rb"); m=YARD::Registry.at("Rack::Utils.unescape"); puts "'$ref' yard: #{m ? [m.visibility, m.signature, m.parameters.inspect, m.docstring.to_s[0,40].inspect].join(" ") : "MISSING"}"' 2>/dev/null)
done
