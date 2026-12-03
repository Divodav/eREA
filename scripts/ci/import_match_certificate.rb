require "fastlane"
require "fastlane_core/configuration/configuration"
require "match"

options = {
  type: "appstore",
  team_id: ENV.fetch("APPLE_TEAM_ID"),
  git_url: ENV.fetch("MATCH_GIT_URL"),
  skip_certificate_matching: true
}

params = FastlaneCore::Configuration.create(Match::Options.available_options, options)
params.load_configuration_file("Matchfile")

Match::Importer.new.import_cert(
  params,
  cert_path: ENV.fetch("APPLE_DISTRIBUTION_CERT_PATH"),
  p12_path: ENV.fetch("APPLE_DISTRIBUTION_P12_PATH"),
  profile_path: ""
)
