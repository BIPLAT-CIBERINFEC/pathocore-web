#!/usr/bin/env bash
# Apply mandatory OTP (TOTP) to an existing Keycloak realm.
#
# Keycloak imports conf/keycloak/realm-*.json only when its database is empty,
# so realms that already exist need this script to receive the same settings:
#   - browser-otp flow: cookie, or username/password + OTP form (both REQUIRED)
#   - direct-grant-otp flow: username + password + OTP (all REQUIRED)
#   - TOTP policy: 6 digits, 30 s, HmacSHA1
#   - pathocore-web client without direct access grants
#
# Users without OTP are asked to register an authenticator app at their next
# browser login. The script is idempotent: running it again changes nothing.
# Back up the Keycloak database before running it against DES or PROD.
#
# It runs kcadm.sh inside the Keycloak container and authenticates against the
# master realm with the container's KC_BOOTSTRAP_ADMIN_* variables unless
# --admin-user is given (the password is then read from KEYCLOAK_ADMIN_PASSWORD
# or prompted). No credential is printed.

set -euo pipefail

ENGINE="docker"
CONTAINER="pathocore-web-pathocore-web-keycloak-1"
REALM=""
ADMIN_USER=""
DRY_RUN=0

usage() {
    cat <<'USAGE'
Usage: enable_mandatory_otp.sh --realm REALM [options]

Options:
  --realm REALM        Realm to update (required), e.g. ciberisciii_datahub
  --engine ENGINE      docker or podman (default: docker)
  --container NAME     Keycloak container (default: pathocore-web-pathocore-web-keycloak-1)
  --admin-user USER    Master-realm admin user (default: container KC_BOOTSTRAP_ADMIN_USERNAME)
  --dry-run            Show what would change without modifying the realm
  -h, --help           Show this help
USAGE
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --realm) REALM="$2"; shift 2 ;;
        --engine) ENGINE="$2"; shift 2 ;;
        --container) CONTAINER="$2"; shift 2 ;;
        --admin-user) ADMIN_USER="$2"; shift 2 ;;
        --dry-run) DRY_RUN=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
done

[[ -n "$REALM" ]] || { echo "--realm is required" >&2; usage >&2; exit 2; }
command -v python3 >/dev/null || { echo "python3 is required on the host" >&2; exit 1; }

KCADM_CONFIG="/tmp/kcadm-mandatory-otp.config"

kc() {
    "$ENGINE" exec -i "$CONTAINER" /opt/keycloak/bin/kcadm.sh "$@" --config "$KCADM_CONFIG"
}

change() {
    # change <description> <kcadm args...>
    local description="$1"; shift
    if [[ "$DRY_RUN" -eq 1 ]]; then
        echo "[dry-run] $description"
    else
        echo "[apply]   $description"
        kc "$@" >/dev/null
    fi
}

json_get() {
    # json_get <python expression over d>, reading JSON on stdin
    python3 -c "import json,sys; d=json.load(sys.stdin); print($1)"
}

login() {
    if [[ -n "$ADMIN_USER" ]]; then
        local password="${KEYCLOAK_ADMIN_PASSWORD:-}"
        if [[ -z "$password" ]]; then
            read -r -s -p "Password for $ADMIN_USER: " password; echo
        fi
        printf '%s' "$password" | "$ENGINE" exec -i -e KC_USER="$ADMIN_USER" "$CONTAINER" sh -c \
            'read -r P; /opt/keycloak/bin/kcadm.sh config credentials --config '"$KCADM_CONFIG"' \
             --server http://localhost:8080 --realm master --user "$KC_USER" --password "$P"' >/dev/null 2>&1
    else
        "$ENGINE" exec "$CONTAINER" sh -c \
            '/opt/keycloak/bin/kcadm.sh config credentials --config '"$KCADM_CONFIG"' \
             --server http://localhost:8080 --realm master \
             --user "$KC_BOOTSTRAP_ADMIN_USERNAME" --password "$KC_BOOTSTRAP_ADMIN_PASSWORD"' >/dev/null 2>&1
    fi
}

cleanup() {
    "$ENGINE" exec "$CONTAINER" rm -f "$KCADM_CONFIG" >/dev/null 2>&1 || true
}
trap cleanup EXIT

flow_exists() {
    kc get authentication/flows -r "$REALM" | json_get "int(any(f['alias']=='$1' for f in d))"
}

# find_step <flow alias> <python match over e>: prints "id requirement priority" or "- - -"
find_step() {
    local path="authentication/flows/${1// /%20}/executions"
    kc get "$path" -r "$REALM" | json_get \
        "' '.join(str(x) for x in next(([e['id'], e['requirement'], e.get('priority')] for e in d if e.get('level')==0 and ($2)), ['-', '-', '-']))"
}

# set_step <flow alias> <label> <id> <current requirement> <current priority> <requirement> <priority>
# Executions created through the admin API all get priority 0, so the order is
# set explicitly; otherwise OTP could run before the user is identified.
set_step() {
    local flow="$1" label="$2" id="$3" cur_req="$4" cur_prio="$5" requirement="$6" priority="$7"
    if [[ "$cur_req" != "$requirement" || "$cur_prio" != "$priority" ]]; then
        change "set $label in '$flow' to $requirement (priority $priority)" \
            update "authentication/flows/${flow// /%20}/executions" -r "$REALM" \
            -b "{\"id\":\"$id\",\"requirement\":\"$requirement\",\"priority\":$priority}"
    fi
}

# ensure_execution <flow alias> <provider> <requirement> <priority>
ensure_execution() {
    local flow="$1" provider="$2" requirement="$3" priority="$4" id cur_req cur_prio
    local match="e.get('providerId')=='$provider' and not e.get('authenticationFlow')"
    read -r id cur_req cur_prio < <(find_step "$flow" "$match")
    if [[ "$id" == "-" ]]; then
        if [[ "$DRY_RUN" -eq 1 ]]; then
            echo "[dry-run] add $provider ($requirement, priority $priority) to '$flow'"
            return
        fi
        change "add $provider to '$flow'" create "authentication/flows/${flow// /%20}/executions/execution" \
            -r "$REALM" -s provider="$provider"
        read -r id cur_req cur_prio < <(find_step "$flow" "$match")
    fi
    set_step "$flow" "$provider" "$id" "$cur_req" "$cur_prio" "$requirement" "$priority"
}

# ensure_subflow <parent alias> <subflow alias> <requirement> <priority>
ensure_subflow() {
    local parent="$1" alias="$2" requirement="$3" priority="$4" id cur_req cur_prio
    local match="e.get('displayName')=='$alias' and e.get('authenticationFlow')"
    read -r id cur_req cur_prio < <(find_step "$parent" "$match")
    if [[ "$id" == "-" ]]; then
        if [[ "$DRY_RUN" -eq 1 ]]; then
            echo "[dry-run] add subflow '$alias' ($requirement, priority $priority) to '$parent'"
            return
        fi
        change "add subflow '$alias' to '$parent'" create "authentication/flows/${parent// /%20}/executions/flow" \
            -r "$REALM" -s alias="$alias" -s type=basic-flow -s provider=registration-page-form \
            -s description="Username, password and OTP"
        read -r id cur_req cur_prio < <(find_step "$parent" "$match")
    fi
    set_step "$parent" "subflow '$alias'" "$id" "$cur_req" "$cur_prio" "$requirement" "$priority"
}

ensure_top_flow() {
    local alias="$1" description="$2"
    if [[ "$(flow_exists "$alias")" == "0" ]]; then
        change "create flow '$alias'" create authentication/flows -r "$REALM" \
            -s alias="$alias" -s providerId=basic-flow -s topLevel=true -s builtIn=false \
            -s description="$description"
    fi
}

login
kc get "realms/$REALM" --fields realm >/dev/null || { echo "Realm $REALM not found" >&2; exit 1; }
echo "Realm: $REALM (container $CONTAINER)"

# Browser flow.
ensure_top_flow "browser-otp" "Browser login with mandatory OTP for every user"
if [[ "$DRY_RUN" -eq 1 && "$(flow_exists browser-otp)" == "0" ]]; then
    echo "[dry-run] add auth-cookie and subflow 'browser-otp forms' (username/password + OTP)"
else
    ensure_execution "browser-otp" "auth-cookie" "ALTERNATIVE" 10
    ensure_subflow "browser-otp" "browser-otp forms" "ALTERNATIVE" 20
    if [[ "$DRY_RUN" -eq 1 && "$(flow_exists "browser-otp forms")" == "0" ]]; then
        echo "[dry-run] add username/password and OTP forms to 'browser-otp forms'"
    else
        ensure_execution "browser-otp forms" "auth-username-password-form" "REQUIRED" 10
        ensure_execution "browser-otp forms" "auth-otp-form" "REQUIRED" 20
    fi
fi

# Direct grant flow.
ensure_top_flow "direct-grant-otp" "Direct grant with mandatory OTP for every user"
if [[ "$DRY_RUN" -eq 1 && "$(flow_exists direct-grant-otp)" == "0" ]]; then
    echo "[dry-run] add username, password and OTP validators to 'direct-grant-otp'"
else
    ensure_execution "direct-grant-otp" "direct-grant-validate-username" "REQUIRED" 10
    ensure_execution "direct-grant-otp" "direct-grant-validate-password" "REQUIRED" 20
    ensure_execution "direct-grant-otp" "direct-grant-validate-otp" "REQUIRED" 30
fi

# CONFIGURE_TOTP must be enabled so users can register their authenticator.
totp_enabled="$(kc get authentication/required-actions/CONFIGURE_TOTP -r "$REALM" | json_get "int(d.get('enabled', False))")"
if [[ "$totp_enabled" != "1" ]]; then
    change "enable required action CONFIGURE_TOTP" update authentication/required-actions/CONFIGURE_TOTP \
        -r "$REALM" -s enabled=true
fi

# Realm OTP policy and flow bindings.
realm_state="$(kc get "realms/$REALM" | json_get \
    "'|'.join(str(d.get(k)) for k in ['otpPolicyType','otpPolicyAlgorithm','otpPolicyDigits','otpPolicyPeriod','otpPolicyLookAheadWindow','otpPolicyCodeReusable','browserFlow','directGrantFlow'])")"
wanted="totp|HmacSHA1|6|30|1|False|browser-otp|direct-grant-otp"
if [[ "$realm_state" != "$wanted" ]]; then
    change "set TOTP policy and bind browser-otp / direct-grant-otp" update "realms/$REALM" \
        -s otpPolicyType=totp -s otpPolicyAlgorithm=HmacSHA1 -s otpPolicyDigits=6 \
        -s otpPolicyPeriod=30 -s otpPolicyLookAheadWindow=1 -s otpPolicyCodeReusable=false \
        -s browserFlow=browser-otp -s directGrantFlow=direct-grant-otp
fi

# Frontend client: no password grant.
read -r client_uuid dag < <(kc get clients -r "$REALM" -q clientId=pathocore-web | json_get \
    "' '.join([d[0]['id'], str(d[0].get('directAccessGrantsEnabled'))]) if d else '- -'")
if [[ "$client_uuid" == "-" ]]; then
    echo "[warn]    client pathocore-web not found in $REALM"
elif [[ "$dag" != "False" ]]; then
    change "disable direct access grants on pathocore-web" update "clients/$client_uuid" -r "$REALM" \
        -s directAccessGrantsEnabled=false
fi

echo "Done."
