# rubydex-rails false-negative audit: fn-sample.tsv (159 lines, 175 rule attributions)

Paths are relative to `.corpus/rdx-APP`. A line with two rules gets one verdict per rule.
Namespace modules (for example `ApplicationCable`, `RuboCop::Cop::Testing`, `Writebook`) are credited because the synthetic
document line `::A::B::C` also references `A` and `A::B`. Their verdict follows the verdict for the child constant the rule named.

| # | app | constant | rule | verdict | evidence |
|---|-----|----------|------|---------|----------|
| 1 | docuseal | DynamicDocumentVersion | associations, class_names | CORRECT, CORRECT | app/models/dynamic_document.rb:29,31 `has_many :versions` / `has_one :current_version, class_name: 'DynamicDocumentVersion'` |
| 2 | thinkroom | YjsDocumentUpdate | associations | CORRECT | app/models/document.rb:48 `has_many :yjs_document_updates`, used in app/services/yjs_persistence.rb:89 |
| 3 | discourse | DiscourseWorkflows::WorkflowPublishHistory | associations, class_names | CORRECT, CORRECT | plugins/discourse-workflows/app/models/discourse_workflows/workflow.rb:27-29 `has_many :publish_history, class_name: "DiscourseWorkflows::WorkflowPublishHistory"` |
| 4 | codetriage | DocClass | associations | CORRECT | app/models/repo.rb:15 `has_many :doc_classes`; app/models/doc_comment.rb:5 `belongs_to :doc_class` |
| 5 | docuseal | AccountAccess | associations | CORRECT | app/models/account.rb:40 `has_many :account_accesses`; preloaded app/controllers/users_controller.rb:19 |
| 6 | writebook-r82 | Access | associations | CORRECT | app/models/user.rb:7 `has_many :accesses`; app/models/book/accessable.rb:5 (no Book::Access, so it resolves to ::Access) |
| 7 | lago | QuantifiedEvent | associations | CORRECT | app/models/customer.rb:90 `has_many :quantified_events` |
| 8 | discourse | AskAiReportSubject | associations, class_names | CORRECT, CORRECT | plugins/discourse-ai/app/models/ask_ai_report.rb:6 `has_many :subjects, class_name: "AskAiReportSubject"` |
| 9 | docuseal | TemplateVersion | associations | CORRECT | app/models/template.rb:73 `has_many :template_versions`; lib/template_versions.rb:17 |
| 10 | redprints-cfp | Evaluation::Reviewer | associations, class_names | CORRECT, CORRECT | app/models/user.rb:7 and app/models/evaluation.rb:3 `class_name: "Evaluation::Reviewer"` |
| 11 | lobsters | ModMailRecipient | associations | CORRECT | app/models/user.rb:72 and app/models/mod_mail.rb:5 `has_many :mod_mail_recipients` |
| 12 | sure | Eval::Result | associations, class_names | CORRECT, CORRECT | app/models/eval/run.rb:5 and eval/sample.rb:5 `has_many :results, class_name: "Eval::Result"` |
| 13 | loomio | Translatable::ClassMethods | boot | CORRECT | concern included at app/models/poll.rb:178 (and 7 more models); `is_translatable` called at poll.rb:179 |
| 14 | chatwoot | Chatwoot::Application | boot | CORRECT | config/application.rb:37 `class Application < Rails::Application` |
| 15 | writebook-r82 | Writebook | boot, templates | CORRECT, **WRONG** | boot: namespace of Writebook::Application config/application.rb:10. templates: the only token is a string, app/views/users/_invite.html.erb:35 `"Link to join Writebook"` |
| 16 | react-starter-kit | ReactStarterKit::Application | boot | CORRECT | config/application.rb:22 |
| 17 | casa | Casa | boot, templates | CORRECT, **WRONG** | boot: namespace of Casa::Application. templates: the token is a hash-key string, app/views/layouts/casa_app.html.erb:20 `"Casa Admin" => ...` |
| 18 | casa | Casa::Application | boot | CORRECT | config/application.rb:10 |
| 19 | writebook-r82 | Writebook::Application | boot | CORRECT | config/application.rb:10 |
| 20 | docuseal | DocuSeal | boot, templates | CORRECT, **WRONG** | boot: namespace of DocuSeal::Application. templates: string `'DocuSeal'` at app/views/layouts/_head_tags.html.erb:2 and shared/_meta.html.erb:4 |
| 21 | discourse | TopicGuardianCanSeeConsistencyCheck::ClassMethods | boot | CORRECT | spec/support/topic_guardian_can_see_consistency_check.rb:43 `prepend` into Guardian (Concern#prepend_features extends ClassMethods); used at spec/lib/guardian_spec.rb:28 |
| 22 | docuseal | DocuSeal::Application | boot | CORRECT | config/application.rb:19 |
| 23 | campfire | Message::Attachment::ClassMethods | boot | CORRECT | included at app/models/message.rb:2; `create_with_attachment!` called at app/models/webhook.rb:73 |
| 24 | flow | Aixle | boot, templates | CORRECT, **WRONG** | boot: namespace of Aixle::Application config/application.rb:23. templates: string at app/views/web/legal/terms_of_service.html.erb:1 `"Aixle Standard Terms and Conditions"` |
| 25 | campfire | ApplicationCable::Connection | channels | CORRECT | `rails/all` (config/application.rb:3); Action Cable's default connection_class resolves "ApplicationCable::Connection" |
| 26 | campfire | PresenceChannel | channels | CORRECT | app/javascript/controllers/presence_controller.js:13 `subscribeTo({ channel: "PresenceChannel" })` |
| 27 | fizzy-r82 | ApplicationCable | channels, tests | CORRECT, CORRECT | namespace of ApplicationCable::Connection (app/channels/application_cable/connection.rb:1); test/channels/application_cable/connection_test.rb:3 wraps ConnectionTest |
| 28 | casa | ApplicationCable | channels | CORRECT | namespace of ApplicationCable::Connection, `rails/all`. In practice unused: no consumer or `turbo_stream_from` anywhere in casa |
| 29 | flow | ApplicationCable::Connection | channels | CORRECT | config/application.rb:15 `require "action_cable/engine"`; config/routes/web.rb:7 `mount ActionCable.server`; frontend app/frontend/shared/lib/actionCableConsumer.ts |
| 30 | campfire | HeartbeatChannel | channels | CORRECT | app/javascript/controllers/refresh_room_controller.js:22 |
| 31 | writebook-r82 | ApplicationCable | channels, tests | CORRECT, CORRECT | namespace of ApplicationCable::Connection; test/channels/application_cable/connection_test.rb:3 |
| 32 | campfire | ReadRoomsChannel | channels | CORRECT | app/javascript/controllers/read_rooms_controller.js:7 |
| 33 | sure | ApplicationCable::Channel | channels | **WRONG** | Abstract base class with no subclass: app/channels/ holds only application_cable/, and no class inherits ApplicationCable::Channel (Turbo uses Turbo::StreamsChannel). Dead in this app |
| 34 | sure | ApplicationCable::Connection | channels | CORRECT | `rails/all`; Turbo stream subscriptions, e.g. app/views/chats/show.html.erb |
| 35 | casa | ApplicationCable::Connection | channels | CORRECT | `rails/all` mounts /cable and resolves the class. Dead in practice: casa has no cable consumer (no `turbo_stream_from`, no `createConsumer`) |
| 36 | loomio | NoticeChannel | channels | CORRECT | vue/src/shared/helpers/message_bus.js:32 `consumer.subscriptions.create("NoticeChannel")` |
| 37 | flow | RunnerGateway::V1::OperationsController | class_names, routes | **WRONG**, CORRECT | class_names: the only string is in a test, test/config/sentry_configuration_test.rb:85 (breadcrumb data, not a lookup); it is scanned because `**/{app,lib,config}/**` matches test/config/. routes: config/routes/runner_gateway.rb:6,10 `scope module: "runner_gateway/v1"` + `"operations#index"`, drawn at config/routes.rb:13-14 when AIXLE_PROCESS_MODE=runner_gateway |
| 38 | discourse | Migrations::Tooling::CLI::CheckCommand | class_names | CORRECT | migrations/tooling/lib/migrations/tooling/register.rb:11 `command_class: "..."`, constantized at migrations/core/lib/migrations/cli/registry.rb:32 |
| 39 | flow | RunnerGateway | class_names, routes | **WRONG**, CORRECT | class_names: credited only through the test-file strings in row 37. routes: namespace of the routed RunnerGateway::V1 controllers |
| 40 | discourse | TurboTests::Flaky::FlakyDetectorFormatter | class_names | CORRECT | lib/turbo_tests/runner.rb:132 passed as `rspec --format`, which constantizes it |
| 41 | flow | PullRequests::Bitbucket | class_names, tests | CORRECT, CORRECT | app/services/pull_requests.rb:10 `"PullRequests::Bitbucket::Provider"`, constantized at :19; test/services/pull_requests/bitbucket/provider_test.rb:5-7 |
| 42 | sure | Onchain::BitcoinAdapter | class_names | CORRECT | app/models/onchain/chains.rb:104 `adapter_class_name: "Onchain::BitcoinAdapter"`, constantized at :42 |
| 43 | flow | Trackers::Youtrack::Provider | class_names | CORRECT | app/services/trackers.rb:13 `"Trackers::Youtrack::Provider"`, constantized at :21 |
| 44 | discourse | Migrations::Converters::CLI::ConvertCommand | class_names | CORRECT | migrations/converters/lib/migrations/converters/register.rb:5 → registry.rb:32 |
| 45 | hackatime | SlackCommand::UpdateSlackChannelCacheJob | class_names | CORRECT | config/initializers/good_job.rb:48 cron `class:` (enable_cron in production, :15) |
| 46 | discourse | Migrations::Importer::CLI::UploadCommand | class_names | CORRECT | migrations/importer/lib/migrations/importer/register.rb:11 → registry.rb:32 |
| 47 | flow | RunnerGateway::V1::OperationResultsController | class_names, routes | **WRONG**, CORRECT | class_names: same test string as row 37. routes: config/routes/runner_gateway.rb:11 `"operation_results#create"` |
| 48 | discourse | Migrations::Importer::CLI | class_names | CORRECT | namespace of register.rb:5,11 command_class strings (constantized) |
| 49 | flow | Web::Company::Projects::TemplateInstallsPolicy | companions | CORRECT | Pundit (Gemfile:61); app/controllers/concerns/authorization_concern.rb:7,19 `authorize([:web,:company,:projects,:template_installs])` from the controller name; template_installs_controller.rb:5 |
| 50 | flow | Api::V1::Projects::Board::Task::StatisticsPolicy | companions | CORRECT | same dynamic_authorize! (api/v1/application_controller.rb:21); statistics_controller.rb:8; route config/routes/web.rb:321 |
| 51 | loomio | TaskSerializer | companions | CORRECT | AMS 0.8 (Gemfile:13); app/controllers/api/v1/snorlax_base.rb:124 `"#{record.class}Serializer".constantize`; tasks_controller.rb:11 |
| 52 | flow | WorkflowRunAssetDashboard | companions | CORRECT | Administrate (Gemfile:45); app/controllers/admin/workflow_run_assets_controller.rb:33; config/routes/web.rb:377 |
| 53 | flow | WorkflowRunDashboard | companions | CORRECT | app/controllers/admin/workflow_runs_controller.rb:5; config/routes/web.rb:376 |
| 54 | flow | ConfigItemDashboard | companions | CORRECT | app/controllers/admin/config_items_controller.rb:19; config/routes/web.rb:366 |
| 55 | chatwoot | PlatformBannerDashboard | companions | CORRECT | Administrate (Gemfile:97); app/controllers/super_admin/platform_banners_controller.rb:1; config/routes.rb:818 |
| 56 | casa | SupervisorPolicy::Scope | companions | CORRECT | app/controllers/supervisors_controller.rb:17 `policy_scope(current_organization.supervisors)` |
| 57 | loomio | ContactMessageSerializer | companions | CORRECT | Api::V1::ContactMessagesController#create (route config/routes.rb:426) → snorlax_base.rb:124 constantize |
| 58 | casa | PlacementPolicy::Scope | companions | CORRECT | app/controllers/placements_controller.rb:9 `policy_scope(@casa_case.placements)` |
| 59 | flow | Api::V1::Projects::ChatChannelsPolicy | companions | CORRECT | chat_channels_controller.rb:8 + dynamic_authorize!; config/routes/web.rb:260 |
| 60 | discourse | ReviewableAiChatMessageSerializer | companions | CORRECT | app/models/reviewable.rb:819 `"#{type}Serializer".constantize`; type registered at plugins/discourse-ai/plugin.rb:205 |
| 61 | lobsters | ResticJob | config_names | CORRECT | config/recurring.yml:18 (production section; solid_queue at config/environments/production.rb:86) |
| 62 | lobsters | WalCheckpointJob | config_names | CORRECT | config/recurring.yml:48 |
| 63 | sure | SecurityHealthCheckJob | config_names | CORRECT | config/schedule.yml:23 (sidekiq-cron, Gemfile:39) |
| 64 | mastodon | Scheduler::ModerationListSynchronizationScheduler | config_names | CORRECT | config/sidekiq.yml:81 (sidekiq-scheduler, Gemfile:87) |
| 65 | chatwoot | Internal::RemoveStaleContactInboxesJob | config_names | CORRECT | config/schedule.yml:51, loaded at config/initializers/sidekiq.rb:4 |
| 66 | chatwoot | Internal::RemoveOrphanConversationsJob | config_names | CORRECT | config/schedule.yml:93 |
| 67 | chatwoot | Internal::DispatchConversationMonitorsJob | config_names | CORRECT | config/schedule.yml:8 |
| 68 | mastodon | Scheduler::PendingAccountsNotificationScheduler | config_names | CORRECT | config/sidekiq.yml:85 |
| 69 | casa | Rails::PolicyGenerator | generators | CORRECT | lib/generators/rails/policy/policy_generator.rb:2 `< Rails::Generators::NamedBase` (`rails g policy`) |
| 70 | lago | NotNullOrganizationIdGenerator | generators | CORRECT | lib/generators/not_null_organization_id/…_generator.rb:3 `< Rails::Generators::NamedBase` |
| 71 | discourse | Rails::PostMigrationGenerator | generators | CORRECT | lib/generators/rails/post_migration_generator.rb:5 |
| 72 | lago | OrganizationIdGeneratorGenerator | generators | CORRECT | lib/generators/organization_id_generator/…_generator.rb:3 |
| 73 | discourse | Rails::PluginMigrationGenerator | generators | CORRECT | lib/generators/rails/plugin_migration_generator.rb:5 |
| 74 | discourse | Rails::PluginPostMigrationGenerator | generators | CORRECT | lib/generators/rails/plugin_post_migration_generator.rb:5 |
| 75 | sure | Provider::FamilyGeneratorTest | generators, tests | **WRONG**, CORRECT | generators: test/lib/generators/provider/family_generator_test.rb:8 is an ActiveSupport::TestCase. It matches because ROOT treats `test/` as an engine root. tests: CORRECT (a real test file) |
| 76 | sure | Provider::GlobalGenerator | generators | CORRECT | lib/generators/provider/global/global_generator.rb:29 (`rails g provider:global`) |
| 77 | real-blog-r4 | ArticlesHelper | helpers | CORRECT | include_all_helpers is at its default. Dead in practice: empty module, app/helpers/articles_helper.rb:1-2 |
| 78 | fizzy-r82 | QrCodesHelper | helpers | CORRECT | `qr_code_image` used in app/views/users/_transfer.html.erb |
| 79 | fizzy-r82 | WebhooksHelper | helpers | CORRECT | app/views/webhooks/show.html.erb (`webhook_action_label`) |
| 80 | pingcrm | ApplicationHelper | helpers | CORRECT | Default include. Dead in practice: empty module, app/helpers/application_helper.rb:1-2 |
| 81 | discourse | EmojiHelper | helpers | CORRECT | app/views/exceptions/_not_found_topics.html.erb (`emoji_codes_to_img`) |
| 82 | casa | CourtOrdersHelper | helpers | CORRECT | app/views/casa_cases/_court_order_fields.html.erb |
| 83 | campfire | CableHelper | helpers | CORRECT | app/views/layouts/application.html.erb (`script_aware_action_cable_meta_tag`) |
| 84 | writebook-r82 | Books::EditingHelper | helpers | CORRECT | app/views/sections/edit.html.erb (`editing_mode_toggle_switch`) |
| 85 | sure | MfaHelper | helpers | CORRECT | app/views/mfa/new.html.erb (`generate_mfa_qr_code`) |
| 86 | mastodon | Admin::Settings::DiscoveryHelper | helpers | CORRECT | app/views/admin/settings/external/show.html.haml |
| 87 | fizzy-r82 | PaginationHelper | helpers | CORRECT | `with_automatic_pagination` in 12 views, e.g. app/views/cards/index.html.erb |
| 88 | campfire | DropTargetHelper | helpers | CORRECT | `drop_target_actions` in app/helpers/messages_helper.rb and rooms_helper.rb |
| 89 | lobsters | BackstopMailbox | mailboxes | CORRECT | app/mailboxes/application_mailbox.rb `routing all: :backstop`; action_mailbox/engine config/application.rb:13 |
| 90 | loomio | InboundEmailMailbox | mailboxes | CORRECT | app/mailboxes/application_mailbox.rb `routing :all => :inbound_email` |
| 91 | sure | TooltipComponentPreview | mailer_previews | CORRECT | ViewComponent::Preview (not a mailer preview). VC 4.12 default path test/components/previews; Lookbook mounted at config/routes.rb:301 (non-prod) |
| 92 | sure | TabsComponentPreview | mailer_previews | CORRECT | same as 91 |
| 93 | hackatime | HeartbeatExportMailerPreview | mailer_previews | CORRECT | `< ActionMailer::Preview`, default path test/mailers/previews |
| 94 | flow | MembershipMailerPreview | mailer_previews | CORRECT | default path test/mailers/previews |
| 95 | lago | OrganizationMailerPreview | mailer_previews | CORRECT | config/environments/development.rb:74 adds spec/mailers/previews |
| 96 | sure | PasswordMailerPreview | mailer_previews | CORRECT | default path |
| 97 | sure | DesignTokensPreview | mailer_previews | CORRECT | ViewComponent::Preview (as 91) |
| 98 | sure | LinkComponentPreview | mailer_previews | CORRECT | ViewComponent::Preview |
| 99 | sure | SegmentedControlComponentPreview | mailer_previews | CORRECT | ViewComponent::Preview |
| 100 | sure | DemoFamilyRefreshMailerPreview | mailer_previews | CORRECT | default path |
| 101 | mastodon | EmailSubscriptionMailerPreview | mailer_previews | CORRECT | config/application.rb:83 adds spec/mailers/previews |
| 102 | sure | IconPickerComponentPreview | mailer_previews | CORRECT | ViewComponent::Preview |
| 103 | lago | AddPaymentReceiptCounterToCustomers | migrations | CORRECT | db/migrate/…:3 `< ActiveRecord::Migration[7.1]` |
| 104 | mastodon | AddMaxScoreToTags | migrations | CORRECT | `< ActiveRecord::Migration[5.2]` |
| 105 | mastodon | DropImports | migrations | CORRECT | `< ActiveRecord::Migration[7.1]` |
| 106 | mastodon | CreateFaspProviders | migrations | CORRECT | `< ActiveRecord::Migration[7.2]` |
| 107 | discourse | EnsuresUniqueAcceptedAnswerPostId | migrations | CORRECT | plugins/discourse-solved/db/migrate/…:3 `< ActiveRecord::Migration[5.2]` |
| 108 | docuseal | TemplatesPreviewController | routes | CORRECT | config/routes.rb:111 `resource :preview, controller: 'templates_preview'` inside `resources :templates` (no module) |
| 109 | fizzy-r82 | Notifications::SettingsController | routes | CORRECT | config/routes.rb:116-117 `namespace :notifications { resource :settings }` |
| 110 | mastodon | Admin::TermsOfService::GeneratesController | routes | CORRECT | config/routes/admin.rb:3,56-57, drawn at config/routes.rb:234 |
| 111 | mastodon | Api::V1::CustomEmojisController | routes | CORRECT | config/routes/api.rb:3,29,78 (api › v1 › resources :custom_emojis) |
| 112 | flow | AzureGitCredentialsController | routes | CORRECT | config/routes/web.rb:18 `"azure_git_credentials#create"`; #create exists |
| 113 | lobsters | StoryUrlsController | routes | CORRECT | config/routes.rb:91-92 `story_urls#all` / `#latest`; both actions exist |
| 114 | mastodon | PrivacyController | routes | CORRECT | config/routes.rb:248 `privacy#show` |
| 115 | sure | Import::CleansController | routes | CORRECT | config/routes.rb:552 `resource :clean, module: :import` |
| 116 | hackatime | Api::V1::Authenticated::StreakController | routes | CORRECT | config/routes.rb:244,246,274,277 |
| 117 | hackatime | Admin::TimelineController | routes | CORRECT | config/routes.rb:67-69 `constraints … { namespace :admin { get "timeline", to: "timeline#show" } }` |
| 118 | fizzy-r82 | My::PasskeyChallengesController | routes | CORRECT | config/routes.rb:188-189 |
| 119 | campfire | Rooms::OpensController | routes | CORRECT | config/routes.rb:82-83 `namespace :rooms { resources :opens }` |
| 120 | flow | RuboCop::Cop::Testing::NoAnyInstance | rubocop | CORRECT | .rubocop.yml:11 require + :75 config |
| 121 | chatwoot | RuboCop::Cop::Style::OneClassPerFile | rubocop | CORRECT | .rubocop.yml:11 require + :218 `Enabled: true` |
| 122 | flow | RuboCop::Cop::Configuration | rubocop | CORRECT | namespace of Configuration/NoEnvInApp (.rubocop.yml:13,55) |
| 123 | flow | RuboCop::Cop::Tenant::ScopedToolLookup | rubocop | CORRECT | .rubocop.yml:14 + :61 |
| 124 | flow | RuboCop::Cop::Tenant | rubocop | CORRECT | namespace of the cop in row 123 |
| 125 | flow | RuboCop::Cop::Database::BoardTaskNumberBypass | rubocop | CORRECT | .rubocop.yml:15 + :68 |
| 126 | flow | RuboCop::Cop::Testing | rubocop | CORRECT | namespace (rows 120, 128) |
| 127 | flow | RuboCop | rubocop | CORRECT | namespace; the gem's own module, reopened |
| 128 | flow | RuboCop::Cop::Testing::NoVendorStubbing | rubocop | CORRECT | .rubocop.yml:12 + :91 |
| 129 | flow | RuboCop::Cop::Configuration::NoEnvInApp | rubocop | CORRECT | .rubocop.yml:13 + :55 |
| 130 | flow | RuboCop::Cop::Database | rubocop | CORRECT | namespace (row 125) |
| 131 | flow | RuboCop::Cop | rubocop | CORRECT | namespace |
| 132 | docuseal | Docuseal::CLOUD_URL | templates | CORRECT | app/views/shared/_navbar_buttons.html.erb:4 (and 6 more views) |
| 133 | docuseal | AccountConfig::TEMPLATE_BUILDER_AUTOSAVE_KEY | templates | CORRECT | app/views/templates/edit.html.erb:10,13 |
| 134 | docuseal | SubmissionsController::FIELD_ICONS | templates | CORRECT | app/views/submissions/show.html.erb:190 |
| 135 | sure | DS::Sparkline::WIDTH | templates | CORRECT | app/components/DS/sparkline.html.erb:1 (component rendered at app/views/bills/_detail.html.erb:52) |
| 136 | mastodon | MediaPlayerHelper::PLAYER_WIDTH | templates | CORRECT | app/views/statuses/_og_image.html.haml:41 `= opengraph …, MediaPlayerHelper::PLAYER_WIDTH` |
| 137 | docuseal | MarkdownToHtml | templates | CORRECT | app/views/submitter_mailer/_custom_content.html.erb:1; start_form/_policy.html.erb:3 |
| 138 | docuseal | Docuseal::CDN_URL | templates | CORRECT | app/views/templates/_embedding.html.erb:59,81 (inside `#{}` interpolation in ERB code) |
| 139 | docuseal | Templates::ProcessDocument::US_LETTER_SIZE | templates | CORRECT | app/views/submissions/show.html.erb:157; submit_form/show.html.erb:140 |
| 140 | sure | Goals::StatusPillComponent | templates | CORRECT | app/views/plans/_goals_card.html.erb:91; goals/card_component.html.erb:18 |
| 141 | sure | Property::SUBTYPES | templates | CORRECT | app/views/properties/_avm_preview.html.erb:25 |
| 142 | sure | ProviderSyncSummary | templates | CORRECT | app/views/trading212_items/_trading212_item.html.erb:89 (and 3 more) |
| 143 | sure | Goals::AccountStackComponent | templates | CORRECT | app/components/goals/card_component.html.erb:62 (CardComponent rendered at app/views/goals/index.html.erb:151) |
| 144 | flow | Api::V1::Projects::WorkflowRunAssetsControllerTest | tests | CORRECT | test/controllers/…_test.rb:8 `< ActionController::TestCase` |
| 145 | sure | Import::MappingsControllerTest | tests | CORRECT | test/controllers/import/mappings_controller_test.rb:3 `< ActionDispatch::IntegrationTest` |
| 146 | flow | Api::V1::Projects::ChatConnectCodesTest | tests | CORRECT | test/integration/…:6 `< ActionDispatch::IntegrationTest` |
| 147 | loomio | DemoEmailDeliveryTest | tests | CORRECT | test/services/demo_email_delivery_test.rb:3 `< ActiveSupport::TestCase` (loomio has a live test/ tree) |
| 148 | flow | Web::Company::Sessions::ArtifactsRenderTest | tests | CORRECT | test/integration/…:5 `< ActionDispatch::IntegrationTest` |
| 149 | lago | AdyenUrlValidator | validators | CORRECT | app/models/payment_providers/adyen_provider.rb:15 `adyen_url: true` |
| 150 | discourse | JsonApiKit::Request::Body::Contract::JsonTypeValidator | validators | CORRECT | lib/json_api_kit/request/body/contract.rb:9 `json_type: :object` (const_get from the Contract class finds the nested validator) |
| 151 | chatwoot | JsonbAttributesLengthValidator | validators | CORRECT | app/models/conversation.rb:81, company.rb:36 |
| 152 | lago | LanguageCodeValidator | validators | CORRECT | app/models/customer.rb:172, organization.rb:208 |
| 153 | flow | TenantIdsValidator | validators | CORRECT | app/models/repository.rb:56, workflow_run.rb:70 |
| 154 | discourse | UniqueAmongValidator | validators | CORRECT | app/models/topic.rb:201 `unique_among:` |
| 155 | flow | ReasoningEffortValidator | validators | CORRECT | app/models/step.rb:34, terminal_session.rb:117 |
| 156 | loomio | PwnedPasswordValidator | validators | CORRECT | app/models/user.rb:56 (production only) |
| 157 | lago | TimezoneValidator | validators | CORRECT | app/models/organization.rb:220, customer.rb:196 |
| 158 | lago | ImageValidator | validators | CORRECT | app/models/organization.rb:216-217 `validates :logo, image: {…}` |
| 159 | lago | CountryCodeValidator | validators | CORRECT | app/models/customer.rb:171, billing_entity.rb:91 |

## Counts per rule (175 attributions)

| rule | correct | wrong | unsure |
|------|---------|-------|--------|
| associations | 12 | 0 | 0 |
| boot | 12 | 0 | 0 |
| channels | 11 | 1 | 0 |
| class_names | 14 | 3 | 0 |
| companions | 12 | 0 | 0 |
| config_names | 8 | 0 | 0 |
| generators | 7 | 1 | 0 |
| helpers | 12 | 0 | 0 |
| mailboxes | 2 | 0 | 0 |
| mailer_previews | 12 | 0 | 0 |
| migrations | 5 | 0 | 0 |
| routes | 15 | 0 | 0 |
| rubocop | 12 | 0 | 0 |
| templates | 12 | 4 | 0 |
| tests | 9 | 0 | 0 |
| validators | 11 | 0 | 0 |
| **total** | **166** | **9** | **0** |

Only one line has no correct rule, so only one is a real false negative: row 33, sure ApplicationCable::Channel.

## Dead regardless of the rule (the rule's mechanism holds)

* casa ApplicationCable::Connection (row 35) and the ApplicationCable module (row 28): Action Cable is loaded, but casa has no consumer.
  Nothing calls `turbo_stream_from` or `createConsumer`, so no socket ever reaches /cable.
* real-blog-r4 ArticlesHelper (row 77) and pingcrm ApplicationHelper (row 80): empty modules. Rails includes them, but they add nothing.
* flow RunnerGateway::V1::* (rows 37, 39, 47): live, but only in the runner-gateway Puma. config/routes.rb:13 draws the routes only when
  AIXLE_PROCESS_MODE=runner_gateway.
