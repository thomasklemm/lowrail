# frozen_string_literal: true

# Operations that read, list or save encrypted columns, which the census's own requests hardly do.
module EncryptionWorkloads
  module_function

  # What Lunchflow's API returns for one account: COUNT transactions, as its client parses them.
  class LunchflowApi
    def initialize(accounts, count)
      @accounts = accounts
      @runs = 0
      @transactions = accounts.to_h do |id|
        [id, Array.new(count) { |i|
          { id: "#{id}-#{i}", accountId: id, amount: -(100 + i * 37 % 9000) / 100.0, currency: "USD", date: (Date.new(2026, 12, 20) - i / 2).iso8601,
            merchant: "Merchant #{i % 23}", description: "Card purchase #{i} at Merchant #{i % 23}", isPending: false }
        }]
      end
    end

    def get_accounts
      @runs += 1
      { accounts: @accounts.map { { id: _1, name: "Checking #{_1}", institution_name: "Census Bank", institution_logo: nil, provider: "census", currency: "USD", status: "ACTIVE" } },
        total: @accounts.size }
    end

    # One new amount per run, as a day's sync brings, so the stored snapshot is rewritten.
    def get_account_transactions(id, **)
      rows = @transactions.fetch(id)
      first = rows.first.merge(amount: -(@runs % 500) / 100.0)
      { transactions: [first, *rows.drop(1)], total: rows.size }
    end

    def get_account_balance(id) = { balance: { amount: 1000 + @runs % 500, currency: "USD" } }
  end

  def sure(c)
    raise "Sure without encryption" unless User.encryption_ready?
    user = User.find_by!(email: "user@example.com")
    family = user.family
    session = user.sessions.create!(user_agent: c::UA, ip_address: "127.0.0.1")
    client = c::Client.new
    client.cookie(*c.signed_cookie(:session_token, session.id))
    4.times do |i|
      email = "census-member-#{i}@example.com"
      family.users.find_by(email: email) || family.users.create!(email: email, password: "Census-password-1!", first_name: "Member", last_name: "Number #{i}", role: "member")
    end
    Sync.where(syncable_type: "LunchflowItem").delete_all
    family.lunchflow_items.where(name: "Census").find_each do |old|
      old.lunchflow_accounts.each { AccountProvider.where(provider_id: _1.id).delete_all }
      LunchflowAccount.where(lunchflow_item_id: old.id).delete_all
      old.delete
    end
    # Sure merges what it fetches into the stored snapshot, so each size of snapshot has a connection of its own.
    connect = lambda do |label, stored|
      item = family.lunchflow_items.create!(name: "Census", api_key: "census-api-key")
      ids = Array.new(3) do |i|
        name = "Census #{label} #{i}"
        account = family.accounts.find_by(name: name) ||
          family.accounts.create!(name: name, balance: 1000, currency: "USD", accountable: CreditCard.new, owner: user) # not Depository: the census picks the first of those
        linked = item.lunchflow_accounts.create!(account_id: "census-#{label}-#{i}", name: "Checking", currency: "USD")
        AccountProvider.create!(account: account, provider: linked)
        linked.account_id
      end
      import = lambda do |size|
        api = LunchflowApi.new(ids, size)
        lambda do
          result = LunchflowItem::Importer.new(LunchflowItem.find(item.id), lunchflow_provider: api).import
          raise "import failed: #{result}" unless result[:success] && result[:transactions_imported] == size * ids.size
          rows = LunchflowAccount.where(lunchflow_item_id: item.id).map { _1.raw_transactions_payload.size } if ENV["SURVEY_CHECK"]
          raise "stored #{rows}" if rows && rows != [stored] * ids.size
        end
      end
      import.call(stored).call
      import
    end
    small = connect.call("small", 30)
    large = connect.call("large", 180)
    [
      c::Op.new("GET settings profile (6 users)", :html, -> { client.get("/settings/profile") }),
      c::Op.new("import bank data (30 rows into 30 stored)", :job, small.call(30)),
      c::Op.new("import bank data (30 rows into 180 stored)", :job, large.call(30)),
      c::Op.new("import bank data (180 rows into 180 stored)", :job, large.call(180)),
    ]
  end

  def docuseal(c)
    user = User.find_by!(email: "ada@census.test")
    client = Census4Workloads.devise_client(c, user)
    WebhookUrl.where("sha1 IN (?)", Array.new(5) { Digest::SHA1.hexdigest("https://example.org/census/#{_1}") }).delete_all
    urls = Array.new(5) { user.account.webhook_urls.create!(url: "https://example.org/census/#{_1}", secret: { "X-Token" => "census" }) }
    token = client.csrf("/settings/webhooks")
    n = [0]
    [
      c::Op.new("GET settings webhooks (5 URLs)", :html, -> { client.get("/settings/webhooks") }),
      c::Op.new("GET settings webhook", :html, -> { client.get("/settings/webhooks/#{urls.first.id}") }),
      c::Op.new("PATCH webhook events", :form, -> {
        client.put("/webhook_preferences/#{urls.first.id}", expect: [200, 204, 302], params: { authenticity_token: token,
          webhook_url: { events: { "form.viewed" => c.flip(n, "1", "0") } } })
      }),
      c::Op.new("GET settings api", :html, -> { client.get("/settings/api") }),
    ]
  end
end
