# Ceiling: Mastodon's one storage module included once instead of extending every attachment.
Paperclip::Attachment.include(Paperclip::Storage.const_get(Paperclip::Attachment.default_options[:storage].to_s.camelize))
Paperclip::Attachment.class_eval { def initialize_storage; end }
