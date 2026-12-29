# frozen_string_literal: true

# Jobs already in the queue: a payload written before the deploy, a retry, and a payload from the other Rails version.
require "test_helper"

class HookProbeTest < ActiveJob::TestCase
  setup do
    @hook = create(:web_hook)
    @version = create(:version, number: "3.2.1")
    @args = { webhook: @hook, protocol: "http", host_with_port: "localhost:1234", version: @version, poll_delivery: false }
    @url = "https://api.hookrelay.dev/hooks///webhook_id-#{@hook.id}"
  end

  should "write the same payload as the other version" do
    data = NotifyWebHookJob.new(**@args).serialize["arguments"]
    puts "PAYLOAD #{data.to_json.gsub(%r{/\d+"}, '/ID"')}"
  end

  # the literal form both versions store, keys in another order as jsonb returns them
  should "run a stored payload" do
    stub = stub_request(:post, @url).to_return_json(status: 200, body: { id: 1 })
    stored = { "version" => { "_aj_globalid" => @version.to_global_id.to_s }, "webhook" => { "_aj_globalid" => @hook.to_global_id.to_s },
               "protocol" => "http", "poll_delivery" => false, "host_with_port" => "localhost:1234",
               "_aj_ruby2_keywords" => %w[webhook protocol host_with_port version poll_delivery] }
    data = JSON.parse(NotifyWebHookJob.new(**@args).serialize.merge("arguments" => [stored]).to_json)
    ActiveJob::Base.execute(data)

    assert_requested stub, times: 1
  end

  should "retry with the same arguments" do
    stub = stub_request(:post, @url).to_return({ status: 500 }, { status: 200, body: { id: 1 }.to_json, headers: { "Content-Type" => "application/json" } })
    perform_enqueued_jobs { NotifyWebHookJob.perform_later(**@args) }

    assert_requested stub, times: 2
  end
end
