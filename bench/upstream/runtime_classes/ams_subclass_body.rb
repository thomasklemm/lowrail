require "active_model_serializers"

ActiveModelSerializers.logger = Logger.new(nil)
class Post < ActiveModelSerializers::Model
  attributes :id, :title, :body, :url, :created_at, :likes
end
class PostSerializer < ActiveModel::Serializer
  attributes :id, :title, :body, :url, :created_at, :likes
end
post = Post.new(id: 1, title: "Hello", body: "Text", url: "https://example.com/1", created_at: "2026-12-30", likes: 3)
options = { scope: 1, scope_name: :current_user }
PostSerializer.new(post, options).serializable_hash
class ChildPostSerializer < PostSerializer; end
UpstreamBench.report("child never used with one, parent was") { ChildPostSerializer.new(post, {}).serializable_hash }
class UsedChildPostSerializer < PostSerializer; end
UpstreamBench.report("child and parent used, scope not read") { UsedChildPostSerializer.new(post, options).serializable_hash }
