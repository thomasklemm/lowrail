#!/bin/bash
# openproject-main-shims.sh: what stops or hides most of OpenProject on main (docs/upstream/app-suites.md, SP1 and OP2 to
# OP6; OP9 in app-suites-2026-12-29.md). Main's tree only.
set -euo pipefail
git apply "$READINESS_MANIFEST_DIR/round-app-suites/openproject-main-classify.patch"                     # OP2, OP5
sed -i 's/ActionMailer::Base.default_url_options.clone/ActionMailer::Base.default_url_options.dup/' lib_static/open_project/static_routing.rb # SP1
grep -q 'default_url_options.dup' lib_static/open_project/static_routing.rb
cat > config/initializers/00_readiness_main.rb <<'RUBY'
ActiveModel::Validations.define_method(:validation_context=) { |context| context_for_validation.context = context } # OP3
String.define_method(:mb_chars) { self }                                                                            # OP4
Statesman::Adapters::ActiveRecord.define_method(:association_join_primary_key) { |reflection| reflection.foreign_key }   # OP6
# OP9: before the schema is loaded, define attribute methods by name instead of loading it, as before d74214f745
ActiveSupport.on_load(:active_record) do
  singleton_class.prepend(Module.new do
    private
      def define_method_attribute(name, owner:, as: name) = schema_loaded? ? super : define_attribute_reader_by_name(name, owner:, as:)
      define_method(:define_method_attribute=) do |name, owner:, as: name|
        schema_loaded? ? super(name, owner:, as:) : define_attribute_writer_by_name(name, owner:, as:)
      end
      def define_attribute_method_proxy(pattern, name, owner:, as:)
        return super if schema_loaded?
        ActiveModel::AttributeMethods::ClassMethods.instance_method(:define_attribute_method_proxy).bind_call(self, pattern, name, owner:, as:)
      end
  end)
end
RUBY
