# osl_vault_item

A helper, not a resource: `osl_vault_item(bag, id, optional: false, vault: false)` reads a
[chef-vault](https://github.com/chef/chef-vault) item from a recipe, resource or helper in any cookbook that
depends on osl-resources. It exists so cookbooks stop reading secrets with `data_bag_item`, which decrypts with the
fleet-wide shared secret every node holds.

It is not `chef_vault_item`: the community `certificate` cookbook redefines that name with a silent fallback, and the
Chef client's own version raises unless `node['chef-vault']['databag_fallback']` is set.

## Behaviour

| Item on the Chef server                                | Result                                                                        |
|--------------------------------------------------------|-------------------------------------------------------------------------------|
| A vault item and this node is in its `_keys` item      | Returns the decrypted `ChefVault::Item`                                       |
| A vault item and this node is not in its keys          | Raises `ChefVault::Exceptions::SecretDecryption`, even with `optional: true` |
| A plain or shared-secret encrypted item                | Returns `data_bag_item(bag, id)`; with `vault: true` raises instead           |
| An encrypted item whose `<id>_keys` item is missing    | Same as the line above: `data_bag_item`, or a raise with `vault: true`        |
| No such item                                           | Raises `ChefVault::Exceptions::ItemNotFound`; with `optional: true` returns `nil` |

A failed decryption always fails the converge, so a vault the node cannot read never falls back to the shared secret.

## Parameters

| Parameter  | Type    | Default | Description                                                                          |
|------------|---------|---------|--------------------------------------------------------------------------------------|
| `bag`      | String  |         | Data bag (vault) name                                                                |
| `id`       | String  |         | Item name                                                                            |
| `optional` | Boolean | `false` | Return `nil` when the item does not exist                                            |
| `vault`    | Boolean | `false` | Raise unless the item is a real vault item (use it for any item that must be a vault) |

## Examples

```ruby
tsig = osl_vault_item('osl_dns', 'acme_tsig_vault', optional: true, vault: true)
```

## Creating a vault

Run from a workstation with admin rights; list every node that reads the item. Use the default keys mode
(never `-K sparse`): the data_bags repo carries exactly the item and its `_keys` item.

```bash
knife vault create <BAG> <ITEM> -J <ITEM>.json -S 'name:<FQDN>' -A <ADMIN>
```

A node that is rebuilt or re-bootstrapped gets a new client key and needs `knife vault refresh <BAG> <ITEM>`. The
data_bags deploy runs `knife upload /data_bags --purge`, so after every create or refresh run `knife download` and commit
`<ITEM>.json` and `<ITEM>_keys.json` to the data_bags repo.

## Tests

The `osl_vault_item` kitchen suite reads a fixture vault under `test/integration/data_bags/osl_vault_test`. It is
encrypted to a throwaway key committed at `test/fixtures/cookbooks/osl-resources-test/files/osl-vault-test.pem`, for
the node name `osl-vault-test` that `kitchen.yml` sets; the key protects nothing. To rebuild the fixture, generate a new
RSA key, then write `secret.json` with `Chef::EncryptedDataBagItem.encrypt_data_bag_item` and `secret_keys.json` with
`ChefVault::ItemKeys.encode_key` (fields `id`, `admins`, `clients`, `search_query`, `mode: default` and one entry named
for the node).
