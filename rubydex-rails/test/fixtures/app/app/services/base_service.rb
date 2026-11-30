class BaseService
  def result = self.class::Result.new
  def label = self.class.const_get(:LABEL)
end
