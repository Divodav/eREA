require "fastlane"
require "fastlane_core/configuration/configuration"
require "fastlane_core/provisioning_profile"
require "match"

profile_path = ENV.fetch("APPLE_PROFILE_PATH")
app_identifier = ENV.fetch("APP_IDENTIFIER")
profile_bundle_id = FastlaneCore::ProvisioningProfile.bundle_id(profile_path)

unless profile_bundle_id == app_identifier
  abort "The provisioning profile bundle ID (#{profile_bundle_id}) does not match #{app_identifier}."
end

options = {
  type: "appstore",
  team_id: ENV.fetch("APPLE_TEAM_ID"),
  git_url: ENV.fetch("MATCH_GIT_URL")
}

params = FastlaneCore::Configuration.create(Match::Options.available_options, options)
params.load_configuration_file("Matchfile")

Match::Importer.new.import_cert(params, cert_path: "", p12_path: "", profile_path: profile_path)
