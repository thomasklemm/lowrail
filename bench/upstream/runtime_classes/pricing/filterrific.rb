# Ceiling: defines each filter's accessor once instead of once per ParamSet.
Filterrific::ParamSet.class_eval do
  def define_and_assign_attr_accessors_for_each_filter(fp)
    model_class.filterrific_available_filters.each do |filter_name|
      self.class.send(:attr_accessor, filter_name) unless self.class.method_defined?(filter_name)
      v = fp[filter_name]
      send("#{filter_name}=", v) if v.present?
    end
  end
end
