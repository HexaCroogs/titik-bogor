# Introduction

REST API for the Titik Bogor cafe discovery and check-in app.

<aside>
    <strong>Base URL</strong>: <code>http://localhost:8000</code>
</aside>

This is the REST API behind the Titik Bogor mobile app.

- **Base path:** every endpoint lives under `/api/v1`.
- **Format:** requests and responses are JSON. Field names are `snake_case`, timestamps are ISO-8601 in UTC.
- **Success:** payloads are wrapped as `{ "data": ... }`.
- **Errors:** every error has the shape `{ "message", "code", "errors"?, "details"? }`. `code` is stable and meant for programs; `message` is meant for people. `errors` lists field-level validation messages.
- **Authentication:** log in to get a token and send it as `Authorization: Bearer <token>`. Tokens expire after 30 days.
- **Rate limits:** 60 requests per minute in general, 10 per minute for login and registration. Exceeding them returns `429` with code `TOO_MANY_REQUESTS`.

