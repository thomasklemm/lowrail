# Channel specs as an app writes them. Run inside a rspec-rails checkout.
module ApplicationCable; class Connection < ActionCable::Connection::Base; identified_by :user; end; end
class ChatChannel < ActionCable::Channel::Base
  def subscribed = stream_from("chat_#{params[:id]}")
  def speak(data) = transmit(data["text"])
end
ActionCable.server.config.connection_class = -> { ApplicationCable::Connection }

RSpec.describe ChatChannel, type: :channel do
  before { stub_connection user: 1 }

  it("confirms") { subscribe(id: 3); expect(subscription).to be_confirmed }
  it("streams") { subscribe(id: 3); expect(subscription).to have_stream_from("chat_3") }
  it("transmits") { subscribe(id: 3); perform :speak, "text" => "hi"; expect(transmissions.last).to eq "hi" }
end

RSpec.describe String, type: :channel do
  it("names the wrong class") { expect { self.class.channel_class }.to raise_error(RuntimeError, /not a channel class/) }
end
