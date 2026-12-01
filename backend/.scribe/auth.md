# Authenticating requests

To authenticate requests, include an **`Authorization`** header with the value **`"Bearer {YOUR_AUTH_KEY}"`**.

All authenticated endpoints are marked with a `requires authentication` badge in the documentation below.

Get a token with <b>Log in</b> (or <b>Register</b>) in the Authentication group, then send it as <code>Authorization: Bearer &lt;token&gt;</code>.
