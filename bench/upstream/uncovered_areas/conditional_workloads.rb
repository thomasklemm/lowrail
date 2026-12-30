# frozen_string_literal: true

# GETs that call fresh_when or stale? in the census apps, next to the census's own GETs.
module ConditionalWorkloads
  module_function

  def get(c, client, name, path, headers: {}, kind: :html) = c::Op.new(name, kind, -> { client.get(path, headers: headers) })

  def fizzy(c)
    identity = Identity.find_by!(email_address: "kevin@37signals.com")
    client = c::Client.new
    client.cookie(*c.signed_cookie(:session_token, identity.sessions.create!.signed_id))
    user = identity.users.find_by!(name: "Kevin")
    account = user.account
    prefix = "/#{account.external_account_id}"
    board = account.boards.find_by!(name: "Writebook")
    card = Current.set(account: account) { board.cards.order(:number).first! }
    [
      get(c, client, "GET events (fresh_when timeline)", "#{prefix}/events"),
      get(c, client, "GET my menu (fresh_when 5 relations)", "#{prefix}/my/menu"),
      get(c, client, "GET board columns stream (fresh_when records)", "#{prefix}/boards/#{board.id}/columns/stream"),
      get(c, client, "GET card board edit (fresh_when relation)", "#{prefix}/cards/#{card.number}/board/edit"),
      get(c, client, "GET notifications tray (fresh_when relation)", "#{prefix}/notifications/tray"),
    ]
  end

  def campfire(c)
    user = User.find_by!(email_address: "david@37signals.com")
    client = c::Client.new
    client.cookie(*c.signed_cookie(:session_token, user.sessions.start!(user_agent: c::UA, ip_address: "127.0.0.1").token))
    room = Room.find_by!(name: "All Talk")
    [
      get(c, client, "GET messages page (fresh_when body digest)", "/rooms/#{room.id}/messages"),
      get(c, client, "GET avatar (stale? record)", "/users/#{user.avatar_token}/avatar"),
    ]
  end

  def rubygems(c)
    client = c::Client.new("HTTP_HOST" => "rubygems.org")
    version = Rubygem.find_by!(name: "rubygem0").public_versions.first!
    json = Census4Workloads.json_headers
    [
      get(c, client, "GET api v2 version.json (stale? record)", "/api/v2/rubygems/rubygem0/versions/#{version.number}.json", headers: json, kind: :json),
      get(c, client, "GET compact index info (stale? etag)", "/info/rubygem0", kind: :json),
    ]
  end

  def sure(c)
    user = User.find_by!(email: "user@example.com")
    client = c::Client.new
    client.cookie(*c.signed_cookie(:session_token, user.sessions.create!(user_agent: c::UA, ip_address: "127.0.0.1").id))
    account = user.family.accounts.where(accountable_type: "Depository").order(:id).first!
    [
      get(c, client, "GET account sparkline (stale? key)", "/accounts/#{account.id}/sparkline"),
      get(c, client, "GET sparkline of a type (stale? key)", "/accountable_sparklines/depository"),
    ]
  end
end
