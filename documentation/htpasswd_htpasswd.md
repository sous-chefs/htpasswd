# htpasswd Resource

Use the `htpasswd` resource to manage users in Apache htpasswd-format files.

## Actions

* `:add` - Add or update a user in an htpasswd file. Creates the file when it does not exist. This is the default action.
* `:overwrite` - Replace the htpasswd file with a single user entry.
* `:delete` - Remove a user entry from an htpasswd file when it exists.

## Properties

| Property | Type | Default | Description |
| --- | --- | --- | --- |
| `file` | String | Resource name | Path to the htpasswd file to manage. |
| `user` | String | None | User entry to add, update, overwrite, or delete. |
| `password` | String | None | Password for `:add` and `:overwrite`. |
| `type` | String | `md5` | Password algorithm. Valid values: `md5`, `bcrypt`, `sha1`, `plaintext`, `crypt`. |
| `mode` | String | `0640` | File mode to apply after the resource changes the file. |

## Examples

Add or update a user with the default Apache MD5 type:

```ruby
htpasswd '/etc/nginx/htpassword' do
  user 'foo'
  password 'bar'
end
```

Add or update a user using SHA1:

```ruby
htpasswd '/etc/nginx/htpassword' do
  user 'foo'
  password 'bar'
  type 'sha1'
end
```

Store an already encrypted Apache MD5 password:

```ruby
htpasswd '/etc/nginx/htpassword' do
  user 'foo'
  password '$apr1$H5Z8CUB.$L3wyxUF1ZDd.oZFlTkJ4X.'
  type 'plaintext'
end
```

Delete a user:

```ruby
htpasswd '/etc/nginx/htpassword' do
  user 'foo'
  action :delete
end
```

The optional `owner` and `group` properties set the destination file's
ownership. Existing ownership is retained when these properties are omitted.
Set `create_parent true` to create a missing parent directory with
`parent_mode` (default `0750`). Set `require_existing true` to require an
existing regular file. Symbolic links and other non-regular destinations
are rejected.

Use `create_only true` with `:add` to leave an existing account untouched.
Use `:update` to change an existing account and fail if it is absent.
`:overwrite` skips rewriting a file whose only account already matches.
With `protect_last_user true`, `:delete` fails before removing the final
account. Malformed or unreadable files cause account actions to fail.
