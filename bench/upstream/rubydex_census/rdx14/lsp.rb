require 'rubydex'
require 'ruby_lsp/internal'
puts [RUBY_VERSION, RubyLsp::VERSION, $LOADED_FEATURES.grep(/rubydex\.so/)].inspect
files = {
  'file:///sig.rbs'=>"class Thread\n  class Mutex\n  end\nend\nclass Mutex = Thread::Mutex\nmodule Psych\nend\nmodule YAML = ::Psych\nmodule Thread::Parser = ::Psych\n",
  'file:///job.rb'=>"LOCK = Mutex.new\nThread::Mutex.new\nYAML.load\nPsych.load\nThread::Parser.load\n"
}
state=RubyLsp::GlobalState.new
store=RubyLsp::Store.new(state)
files.each do |uri,source|
  store.set(uri: URI(uri),source:source,version:1,language_id: :ruby) if uri.end_with?('.rb')
  state.graph.index_source(uri,source,uri.end_with?('.rbs') ? 'rbs' : 'ruby')
end
state.graph.resolve
doc=store.get(URI(files.keys.last))
[[0,8],[1,9],[2,1],[3,1],[4,10],[1,1]].each do |line,ch|
  pos={line:line,character:ch}
  params={position:pos,newName:'Replacement'}
  puts "#{line}:#{ch} #{files.values.last.lines[line].strip}"
  puts RubyLsp::Requests::Definition.new(doc,state,pos,Prism::Dispatcher.new,RubyLsp::SorbetLevel.ignore).perform.to_json
  result=RubyLsp::Requests::Rename.new(state,store,doc,params).perform
  puts result.to_json
  next unless result
  JSON.parse(result.to_json).fetch('changes').each do |uri, edits|
    edits.each do |e|
      a,b=e['range'].values_at('start','end'); str=files[uri].lines[a['line']].chomp
      puts "#{uri}: #{str} => #{str[0...a['character']]}#{e['newText']}#{str[b['character']..]}"
    end
  end
end
