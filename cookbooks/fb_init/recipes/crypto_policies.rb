# Make the system-wide TLS defaults (OpenSSL, GnuTLS, NSS, etc.) prefer
# PQ hybrid key exchange, then P-384, and only then the 256-bit curves
# (X25519, P-256), which should now be treated as suspect. They stay in
# the list as a last resort for compatibility.
#
# On EL this is owned by crypto-policies, so rather than editing the
# generated OpenSSL config, we add a policy module on top of DEFAULT.
# Services that set their own groups (Apache, Postfix) are unaffected.
policy_name = 'P384FIRST'
policy = "DEFAULT:#{policy_name}"

groups = %w{SECP384R1 X25519 SECP256R1}
if node.el_min_version?(10)
  # EL9's policy has no ML-KEM, so only EL10+ can put it first
  groups.unshift('MLKEM768-X25519')
end

package 'crypto-policies-scripts' do
  action :upgrade
end

execute 'apply crypto-policy' do
  command "update-crypto-policies --set #{policy}"
  action :nothing
end

file "/etc/crypto-policies/policies/modules/#{policy_name}.pmod" do
  owner 'root'
  group 'root'
  mode '0644'
  content <<~EOF
    # This file is controlled by Chef - do not edit!
    group = #{groups.join(' ')}
  EOF
  # re-apply when the module changes, even if the policy is already set
  notifies :run, 'execute[apply crypto-policy]', :immediately
end

execute 'ensure crypto-policy is set' do
  command "update-crypto-policies --set #{policy}"
  not_if do
    shell_out('update-crypto-policies', '--show').stdout.strip == policy
  end
end
