# db/seeds/admin.rb

# The one real (non-persona) account: an active system admin, from the encrypted
# credentials (bin/rails credentials:edit). Loaded by db/seeds.rb in every
# environment, and the only thing it does in production. Stops with a clear error
# rather than create an account with a blank or weak password. The name comes from
# admin_first_name / admin_last_name, or is "Site Admin" (editable in the app) when
# they aren't set. An existing account keeps its password; only its role and status
# are set.

ADMIN_MIN_PASSWORD_LENGTH = 12 unless defined?(ADMIN_MIN_PASSWORD_LENGTH)

credentials = Rails.application.credentials
%i[admin_email admin_password].each do |key|
  next if credentials[key].present?

  raise "db/seeds: #{key} is missing from the credentials; add it with bin/rails credentials:edit " \
        "(RAILS_ENV=#{Rails.env}) before seeding"
end
unless credentials[:admin_password].is_a?(String)
  raise "db/seeds: admin_password must be text (quote it in the credentials)"
end
if credentials[:admin_password].length < ADMIN_MIN_PASSWORD_LENGTH
  raise "db/seeds: admin_password must be at least #{ADMIN_MIN_PASSWORD_LENGTH} characters"
end

admin = User.find_or_create_by!(email_address: credentials[:admin_email].strip.downcase) do |u|
  u.first_name = credentials[:admin_first_name].presence || "Site"
  u.last_name  = credentials[:admin_last_name].presence || "Admin"
  u.password = credentials[:admin_password]
  u.password_confirmation = credentials[:admin_password]
end
admin.update!(role: "system_admin", status: "active")
