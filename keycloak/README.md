# Keycloak Realm and Theme

The PathoCore platform manages Keycloak as a deployment add-on. The
repository-owned realm templates are:

- `conf/keycloak/realm-test.json` for disposable local/test deployments.
- `conf/keycloak/realm-production.json` for production deployments.

They define the `ciberisciii_datahub` group model, the frontend/API clients,
the shared `pathocore-common` client scope, and the bundled email theme. They
are templates, not running Keycloak state.

## Rendering lifecycle

`container_install.sh` reads the protected settings selected for the Keycloak
add-on, renders the selected JSON template into `KEYCLOAK_IMPORT_PATH`, and
mounts that directory read-only in Keycloak. Rendering substitutes the realm
name, frontend callback URL and SMTP settings without writing production values
back into the repository.

For a production deployment, edit only the protected file below
`deployment/settings/`:

```text
deployment/settings/keycloak_production_settings.txt
```

For local/test, `conf/keycloak/keycloak_test_settings.txt` selects Mailpit and
the disposable realm import path.

Keycloak imports a realm only when its database is empty. Changing a template
or its settings does not alter an existing realm. Recreate the disposable test
Keycloak volume to validate a fresh import. In production, manage existing
realm changes explicitly and back up the Keycloak database before modifying it.

## Authorization model

The realm emits standard identity claims and complete Keycloak group paths. The
APIs use the following groups for authorization:

```text
/use-cases/<use-case>/view
/use-cases/<use-case>/admin
/superusers
```

The `pathocore-web` client performs browser login. `pathocore-api` and
`mepram-api` are API audiences. The `pathocore-common` client scope adds
identity claims, group membership and the PathoCore API audience to frontend
tokens.

## Two-factor authentication

Every user of the realm must use a one-time password (TOTP) from an
authenticator app (FreeOTP, Google Authenticator, Microsoft Authenticator).
The realm templates configure it with Keycloak built-in features only:

- `browser-otp` is the realm browser flow: an existing SSO cookie, or the
  username/password form followed by the OTP form, both `REQUIRED`. A user
  without OTP is asked to scan a QR code at the next login (required action
  `CONFIGURE_TOTP`); afterwards every login asks for the code. Removing the
  OTP from the account console only triggers the setup again.
- `direct-grant-otp` is the realm direct grant flow: password grants must
  include a valid `totp` parameter, so no client can obtain a token with a
  password alone. `pathocore-web` has direct access grants disabled; it uses
  the authorization code flow with PKCE.
- OTP policy: TOTP, 6 digits, 30 seconds, `HmacSHA1`, codes not reusable.

The APIs only accept bearer tokens issued to the frontend, so they inherit
the second factor without changes. The PathoCore API administration client
authenticates against the `master` realm and is not affected.

A user who loses the device is recovered by an administrator: *Users* →
user → *Credentials* → delete the OTP credential. The next login asks the
user to register a new authenticator.

### Existing realms

Realm templates are only imported into an empty database, so DES and PROD
need `keycloak/scripts/enable_mandatory_otp.sh` to receive the same settings.
The script is idempotent and runs `kcadm.sh` inside the Keycloak container.

Like `scripts/smoke_test.sh`, it reads the deployment that `container_install.sh`
generated: the realm comes from `KEYCLOAK_REALM` in `.env.<mode>.file`, and the
Keycloak container is located through the Compose file with the selected
engine. Pass the same `--engine` used to install. Back up the Keycloak database
first, then preview and apply:

```bash
bash keycloak/scripts/enable_mandatory_otp.sh --engine podman --dry-run
bash keycloak/scripts/enable_mandatory_otp.sh --engine podman
```

Add `--test` for the test deployment. `--env_file`, `--compose_file`,
`--realm` and `--container` override the detected values. By default the
script authenticates with the container `KC_BOOTSTRAP_ADMIN_*` variables; use
`--admin-user` to log in as another master-realm administrator (the password is
read from `KCADM_PASSWORD` or prompted).

To roll back, set the realm *Browser flow* and *Direct grant flow* bindings back
to `browser` and `direct grant` in the admin console.

## Email theme

The application-owned theme is mounted through `ADDONS.keycloak.MOUNTS`:

```text
keycloak/themes/pathocore -> /opt/keycloak/themes/pathocore
```

The realm selects it using `KEYCLOAK_EMAIL_THEME`. SMTP values are configured
through the `KEYCLOAK_SMTP_*` settings. In tests, Mailpit exposes its inbox on
the configured loopback port. Production must use the SMTP endpoint provided by
the deployment environment.
