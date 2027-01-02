require "active_model_serializers"

ActiveModelSerializers.logger = Logger.new(nil)
class Post < ActiveModelSerializers::Model
  attributes :id, :title, :body, :url, :created_at, :likes
end
class PostSerializer < ActiveModel::Serializer
  attributes :id, :title, :body, :url, :created_at, :likes
end
class OwnPostSerializer < PostSerializer
  attribute(:liked) { current_user == 1 }
end

post = Post.new(id: 1, title: "Hello", body: "Text", url: "https://example.com/1", created_at: "2026-12-30", likes: 3)
options = { scope: 1, scope_name: :current_user }
UpstreamBench.report("scope not read") { PostSerializer.new(post, options).serializable_hash }
UpstreamBench.report("scope read once") { OwnPostSerializer.new(post, options).serializable_hash }
UpstreamBench.report("no scope_name") { PostSerializer.new(post, {}).serializable_hash }
# The same without a scope_name, for a class that is also built with one in this process.
class MixedPostSerializer < PostSerializer; end
MixedPostSerializer.new(post, options).serializable_hash
UpstreamBench.report("no scope_name, class also used with one") { MixedPostSerializer.new(post, {}).serializable_hash }
