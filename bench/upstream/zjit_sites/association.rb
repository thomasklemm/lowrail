# frozen_string_literal: true

IDEAL = File.basename(ENV.fetch("UPSTREAM_BENCH_TREE")) == "ideal"

class Owner
  def initialize(i)
    instance_variable_set("@memo#{i}", true)
    @association_cache = { author: Class.new.new }
  end

  def association(name)
    association = association_instance_get(name)
    raise if association.nil?
    association
  end

  private def association_instance_get(name) = association_cache[name]
  protected def association_cache = @association_cache ||= {}
end

owners = Array.new(12) { |i| Class.new(Owner).new(i) }
owners.fill(owners.first) if IDEAL
owners.each { |owner| 500.times { owner.association(:author) } }
UpstreamBench.report("chain") { owners.each { |owner| owner.association(:author) } }
