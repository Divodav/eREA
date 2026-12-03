require "fastlane"
require "fastlane_core/configuration/configuration"
require "match"

options = {
  type: "appstore",
  team_id: ENV.fetch("APPLE_TEAM_ID"),
  git_url: ENV.fetch("MATCH_GIT_URL"),
  api_key: {
    key_id: ENV.fetch("APP_STORE_KEY_ID"),
    issuer_id: ENV.fetch("APP_STORE_ISSUER_ID"),
    key_content: ENV.fetch("APP_STORE_KEY_CONTENT_BASE64"),
    is_key_content_base64: true
  }
}

params = FastlaneCore::Configuration.create(Match::Options.available_options, options)
params.load_configuration_file("Matchfile")

Match::Importer.new.import_cert(
  params,
  cert_path: ENV.fetch("APPLE_DISTRIBUTION_CERT_PATH"),
  p12_path: ENV.fetch("APPLE_DISTRIBUTION_P12_PATH"),
  profile_path: ""
)

# Remove the earlier files created with skip_certificate_matching, which used
# the generic filename "distribution" instead of Apple's certificate ID.
storage = Match::Storage.from_params(params)
storage.download
stale_files = %w[
  certs/distribution/distribution.cer
  certs/distribution/distribution.p12
].select { |path| File.exist?(File.join(storage.working_directory, path)) }
storage.save_changes!(files_to_delete: stale_files) unless stale_files.empty?
storage.clear_changes
