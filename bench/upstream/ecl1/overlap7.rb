ENV['ONLY']='^overlap7'
require_relative 'probe'
require 'timeout'
def pause_child(klass)
  class << klass
    attr_accessor :arrived,:resume
    def inheritance_column
      if Thread.current[:hold]
        Thread.current[:hold]=false
        arrived << true
        resume.pop(timeout: 5)
      end
      super
    end
  end
  klass.arrived,klass.resume=Queue.new,Queue.new
  loader=Thread.new { Thread.current[:hold]=true; klass.load_schema }
  raise 'no pause' unless klass.arrived.pop(timeout: 5)
  begin
    resetter=Thread.new { User.reset_column_information }
    Timeout.timeout(3) { Thread.pass until resetter.stop? && resetter.backtrace.any? { |s| s.include?('reload_schema_contexts_from_cache') } }
    yield
  ensure
    klass.resume << true
    loader.value; resetter.value
  end
end
[:parent, :middle].each do |kind|
  [:valid, :save, :two_loads, :copy].each do |mode|
    test("overlap7 #{kind} #{mode}") do
      model = kind==:parent ? User : Admin
      child = kind==:parent ? Admin : Root
      model.load_schema
      resize(510)
      record=wide(model,300)
      child.table_name='admins'
      DB.change_column(:users,:phone,:string,limit:255)
      result=pause_child(child) do
        case mode
        when :valid
          [record.valid?,record.errors.details,model.columns_hash['phone'].limit]
        when :save
          [record.save,record.errors.details,model.columns_hash['phone'].limit]
        when :two_loads
          blocked=Queue.new; proceed=Queue.new
          model.singleton_class.define_method(:load_schema!) do
            if Thread.current[:block_hook]
              blocked << true
              proceed.pop(timeout: 4)
            end
            super()
          end
          second=Thread.new { Thread.current[:block_hook]=true; model.load_schema }
          raise 'hook not reached' unless blocked.pop(timeout: 3)
          begin
            [model.columns_hash['phone'].limit,record.valid?,record.errors.details,record.save,proceed.empty? && second.stop?]
          ensure
            proceed << true; second.value
          end
        when :copy
          copy=model.dup
          copy.define_singleton_method(:name) { 'Copy' }
          r=wide(copy,300)
          [copy.columns_hash['phone'].limit,err(r)]
        end
      end
      [result,err(record),model.columns_hash['phone'].limit,model.count]
    end
  end
end
