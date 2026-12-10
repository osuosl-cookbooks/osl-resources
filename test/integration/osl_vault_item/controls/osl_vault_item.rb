describe json('/etc/osl_vault_item.json') do
  its('vault') { should eq 'vault-test-password' }
  its('plain') { should eq 'plain-test-password' }
  its('absent') { should eq true }
end
