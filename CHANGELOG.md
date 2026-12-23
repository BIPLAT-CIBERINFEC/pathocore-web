# BIPLAT-CIBERINFEC/pathocore-web: Changelog

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## v1.2.0dev pathocore-web

### `Changed`

- [#51](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/51) Remove the Docker build cache of the development host at the end of each successful `ciber-deploy-dev` run.
- [#50](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/50) Sync the orchestrator with BU-ISCIII deployment standards 7b29057: Keycloak can reach host services, such as the SMTP relay, through `host.docker.internal`.
- [#48](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/48) Sync the orchestrator with BU-ISCIII deployment standards 429f6f3: quiet Compose validation in the installer and updated `LEAME.md`.
- [#49](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/49) Support production mode in `ciber-deploy-dev` with the protected settings of the host, and require an explicit `DEPLOY_MODE`.
- [#39](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/39) Sync the orchestrator with BU-ISCIII deployment standards 9856527 and record the standard revision in the scaffold state.
- [#37](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/37) Migrate the web orchestrator to the BU-ISCIII deployment standard, including shared Keycloak configuration, Apache and Mailpit test services.
- [#24](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/24) Simplify deployment environment variables
- [#33](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/33) Move SMTP relay ownership out of the web orchestrator and pass email backend settings to PathoCore API.

### `Added`

- [#46](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/46) Require OTP (TOTP) two-factor authentication for every user of the PathoCore realm, disable password grants for `pathocore-web`, and add `keycloak/scripts/enable_mandatory_otp.sh` to apply it to existing realms.
- [#44](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/44) Add the `ciber-deploy-dev` workflow: continuous deployment to the development host through a self-hosted runner, gated by CI and by approval in the `dev` environment, with rollback.
- [#40](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/40) Add a CI workflow that builds the Docker image and reports ESLint results.
- [#23](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/23) Require review notes for rejected and revoked access requests
- [#27](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/27) Expose OMOP proxy origin settings
- [#30](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/30) Pass PathoCore API CSRF trusted origins from the orchestrator
- [#34](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/34) Add the PathoCore Keycloak email theme and account recovery realm settings.
- [#35](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/35) Add an optional Apache reverse-proxy profile for local and shared development testing.

### `Fixed`

- [#45](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/45) Validate `DEPLOY_HEALTH_URLS` before deploying in `ciber-deploy-dev` and report the real HTTP code of each health check.
- [#41](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/41) Fix ESLint errors: escape quotes in JSX text and report `react-hooks/set-state-in-effect` as a warning until the affected effects are refactored.
- [#25](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/25) Fixed issues with podman-compose ps -q
- [#29](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/29) Render Apache reverse proxy configuration before production startup

### `Dependencies`

- [#47](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/47) Update Next.js to 16.5.3, next-auth to 5.0.0-beta.32 and the remaining dependencies to their patched versions.

### `Deprecated`

## v1.1.0 pathocore-web - "Olive Realgar Camel" 2026/07/23

### `Changed`

- [#14](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/14) Align the test stack with PathoCore API `/api/v1` routing and simplified use-case groups.

### `Added`

- [#12](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/12) Use MePRAM OMOP API bootstrap for superuser creation
- [#13](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/13) Add production orchestrator support for PathoCore API, MePRAM OMOP API, Keycloak and web services.

### `Fixed`

### `Dependencies`

### `Deprecated`


## v1.0.0 pathocore-web - "Initial Release" 2026/06/01

### `Changed`

- [#1](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/1) Consolidate the first generic PathoCore databrowser views.
- [#2](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/2) Keep the generic databrowser project-agnostic and add the first use-case mockup flow.
- [#4](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/4) Split public databrowser access from Keycloak-protected use-case routes.
- [#5](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/5) Move MEPRAM use-case panels from mock data toward live API-backed data.

### `Added`

- [#1](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/1) Add React/Vite databrowser pages for home, overview, schema, metadata and variants.
- [#2](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/2) Add MEPRAM use-case pages, maps, explorer, alerts and reusable data panels.
- [#3](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/3) Add on-demand metadata property distribution views by pathogen, year and location.
- [#4](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/4) Add Docker test/prod orchestration, Apache, Adminer, Keycloak and reproducible realm rendering.
- [#4](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/4) Add Keycloak PKCE login, auth callback handling and protected use-case route guards.
- [#5](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/5) Add live MEPRAM API client integration and live isolate/data overview support.

### `Fixed`

- [#3](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/3) Hide empty metadata charts while keeping zero-sample properties discoverable.
- [#4](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/4) Fix Docker/Vite Keycloak redirect and callback handling for local testing.
- [#5](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/5) Fix use-case isolate explorer and live MEPRAM rendering edge cases.
- [#6](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/6) Persist Keycloak test realm session/token timeout settings in the rendered import.
- [#6](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/6) Sanitize test realm users to explicit demo-only credentials before public release.

### `Dependencies`

| Tool / library | Version |
| -------------- | ------- |
| React | 18.3.1 |
| Vite | 5.4.10 |
| TypeScript | 5.6.2 |
| Tailwind CSS | 3.4.17 |
| React Router | 6.30.3 |
| Recharts | 3.8.1 |
| framer-motion | 12.38.0 |
| lucide-react | 1.7.0 |
| Keycloak container | 26.6.1 |
| MySQL container | 8.0 |

### `Deprecated`

- [#5](https://github.com/BIPLAT-CIBERINFEC/pathocore-web/pull/5) Keep simulated use-case data only as a development fallback; release deployments should use live API mode.
