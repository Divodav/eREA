require "fastlane"
require "fileutils"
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

storage = Match::Storage.from_params(params)

begin
  storage.download

  encryption = Match::Encryption.for_storage_mode(params[:storage_mode], {
    git_url: params[:git_url],
    s3_bucket: params[:s3_bucket],
    s3_skip_encryption: params[:s3_skip_encryption],
    working_directory: storage.working_directory,
    force_legacy_encryption: params[:force_legacy_encryption]
  })
  encryption.decrypt_files if encryption

  profile_type = Match.profile_type_sym(params[:type])
  profile_directory = File.join(storage.prefixed_working_directory, "profiles", profile_type.to_s)
  FileUtils.mkdir_p(profile_directory)

  profile_extension = FastlaneCore::ProvisioningProfile.profile_extension(profile_path)
  profile_type_name = Match::Generator.profile_type_name(profile_type)
  destination = File.join(profile_directory, "#{profile_type_name}_#{profile_bundle_id}#{profile_extension}")

  FileUtils.cp(profile_path, destination)
  encryption.encrypt_files if encryption
  storage.save_changes!(files_to_commit: [destination], custom_message: "[eREA] Import App Store profile for #{profile_bundle_id}")
ensure
  storage.clear_changes if storage
end
