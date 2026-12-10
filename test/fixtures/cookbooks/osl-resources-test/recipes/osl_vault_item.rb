# The vault in test/integration/data_bags is encrypted to this throwaway key
# for the node name kitchen.yml sets; it protects nothing.
directory '/etc/chef' do
  mode '0755'
end.run_action(:create)

cookbook_file '/etc/chef/osl-vault-test.pem' do
  source 'osl-vault-test.pem'
  mode '0600'
  sensitive true
end.run_action(:create)

vault = osl_vault_item('osl_vault_test', 'secret', vault: true)
plain = osl_vault_item('osl_vault_test', 'plain')
absent = osl_vault_item('osl_vault_test', 'absent', optional: true)

file '/etc/osl_vault_item.json' do
  content JSON.pretty_generate(vault: vault['password'], plain: plain['password'], absent: absent.nil?)
  mode '0600'
  sensitive true
end
