MODE = ENV.fetch('MODE','head')
puts "MODE=#{MODE}"
$stdout.sync = true
class << RubyVM::InstructionSequence
  def load_iseq(path)
    return if MODE == 'head' || !path.end_with?('/activerecord/lib/active_record/model_schema.rb')
    src = IO.popen(['git','show','c975c8e124c9098c5309148b8e24408ac404052a:activerecord/lib/active_record/model_schema.rb'], &:read)
    raise 'failed to get parent' if src.empty?
    if MODE == 'local'
      src.sub!('reload_schema_from_cache if context.equal?(current_schema_context)', 'reload_schema_from_cache(false) if context.equal?(current_schema_context)') or raise
    elsif MODE == 'defer'
      src.sub!("          @load_schema_monitor.synchronize do\n            if table = context.loaded_mapped_table", <<'RUBY'.chomp) or raise
          failures = Thread.current[:active_record_schema_failures]
          outermost = !failures
          failures = Thread.current[:active_record_schema_failures] = [] if outermost
          @load_schema_monitor.synchronize do
            if table = context.loaded_mapped_table
RUBY
      src.sub!('                reload_schema_from_cache if context.equal?(current_schema_context)', <<'RUBY'.chomp) or raise
                if context.equal?(current_schema_context)
                  reload_schema_from_cache(false)
                  failures << self
                end
RUBY
      src.sub!("        end\n      end\n\n      # The slot of each attribute", <<'RUBY'.chomp) or raise
        ensure
          if outermost
            Thread.current[:active_record_schema_failures] = nil
            failures.each { |model| model.send(:reload_subclass_schemas) }
          end
        end
      end

      # The slot of each attribute
RUBY
      src.sub!(/          if recursive\n            subclasses.each do \|descendant\|\n              descendant.send\(:reload_schema_from_cache\)\n            end\n          end/, <<'RUBY'.chomp) or raise
          reload_subclass_schemas if recursive
        end

        def reload_subclass_schemas
          subclasses.each do |descendant|
            descendant.send(:reload_schema_from_cache)
          end
RUBY
    end
    puts 'using parent source' if MODE == 'base'
    compile(src,path,path,1)
  end
end
