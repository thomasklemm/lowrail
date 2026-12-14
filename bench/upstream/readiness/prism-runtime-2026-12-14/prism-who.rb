module PrismWho
  private def require(name)
    if name == "prism" && !$prism_seen
      $prism_seen = true
      warn "PRISM REQUIRED FROM:\n  " + caller.reject { |l| l.include?("bootsnap") || l.include?("<internal:") }.first(6).join("\n  ")
    end
    super
  end
end

Object.prepend(PrismWho)
