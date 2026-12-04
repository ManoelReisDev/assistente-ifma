#!/bin/sh
set -eu

auth_file=/tmp/caddy-auth.caddy
user=${CADDY_BASIC_AUTH_USER:-}
password_hash=${CADDY_BASIC_AUTH_HASH:-}

if [ -n "$user" ] || [ -n "$password_hash" ]; then
    if [ -z "$user" ] || [ -z "$password_hash" ]; then
        echo "Configure CADDY_BASIC_AUTH_USER e CADDY_BASIC_AUTH_HASH juntos." >&2
        exit 1
    fi
    case "$user" in
        *[!a-zA-Z0-9._@-]*)
            echo "CADDY_BASIC_AUTH_USER aceita apenas letras, números, ponto, hífen, sublinhado e @." >&2
            exit 1
            ;;
    esac
    case "$password_hash" in
        \$2a\$[0-9][0-9]\$*)
            if [ "${#password_hash}" -ne 60 ]; then
                echo "CADDY_BASIC_AUTH_HASH deve ser um hash bcrypt válido." >&2
                exit 1
            fi
            ;;
        *)
            echo "CADDY_BASIC_AUTH_HASH deve ser um hash bcrypt gerado pelo Caddy." >&2
            exit 1
            ;;
    esac
    printf 'basic_auth {\n    %s %s\n}\n' "$user" "$password_hash" > "$auth_file"
else
    : > "$auth_file"
fi

caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile
exec caddy run --config /etc/caddy/Caddyfile --adapter caddyfile
