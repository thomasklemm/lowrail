class CreatePost < BaseService
  Result = Struct.new(:post)
  LABEL = "create"
  UNUSED = 1
end
