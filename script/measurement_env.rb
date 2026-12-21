# frozen_string_literal: true

module MeasurementEnv
  def self.isolate!(github: false)
    @github ||= ENV.slice("GH_TOKEN", "GITHUB_TOKEN") if github
    @database_override ||= database_override
    allowed = File.read(File.join(__dir__, "measurement-env")).split
    ENV.replace(ENV.slice(*(allowed - ENV.fetch("AMP_SECRET_ENV_NAMES", "").scan(/\w+/))))
  end

  def self.database_override = @database_override || ENV.keys.find { _1.end_with?("DATABASE_URL") }
  def self.command(*cmd) = @github && cmd.first == "gh" ? [@github, *cmd] : cmd
end
