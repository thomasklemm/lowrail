HttpAcceptLanguage::Middleware.prepend(Module.new do
  def call(env)
    env["http_accept_language.parser"] = HttpAcceptLanguage::Parser.new(env["HTTP_ACCEPT_LANGUAGE"])
    @app.call(env)
  end
end)
