host := `uname -n`

[private]
default:
    @just --list

switch:
    #!/usr/bin/env bash
    set -euo pipefail
    sudo true
    if [[ -t 1 ]] && command -v nom >/dev/null 2>&1; then
      sudo nixos-rebuild switch --flake ".#{{host}}" --log-format internal-json -v |& nom --json
    else
      sudo nixos-rebuild switch --flake ".#{{host}}"
    fi

switch-remote target:
    #!/usr/bin/env bash
    set -euo pipefail
    if [[ ! "{{target}}" =~ ^[A-Za-z0-9][A-Za-z0-9-]*$ ]]; then
      echo "switch-remote: target must be a plain hostname (letters, digits, hyphens)" >&2
      exit 1
    fi
    args=(--flake ".#{{target}}" --target-host "{{target}}" --build-host "{{target}}" --sudo --ask-elevate-password --no-reexec)
    if [[ -t 1 ]] && command -v nom >/dev/null 2>&1; then
      nixos-rebuild switch "${args[@]}" --log-format internal-json -v |& nom --json
    else
      nixos-rebuild switch "${args[@]}"
    fi

build target=host:
    #!/usr/bin/env bash
    set -euo pipefail
    attr=".#nixosConfigurations.{{target}}.config.system.build.toplevel"
    if [[ -t 1 ]] && command -v nom >/dev/null 2>&1; then
      nom build "$attr"
    else
      nix build "$attr"
    fi

check:
    nix flake check

fmt:
    nix fmt

update *inputs:
    nix flake update {{inputs}}

deploy target:
    #!/usr/bin/env bash
    set -euo pipefail
    if [[ ! "{{target}}" =~ ^[A-Za-z0-9][A-Za-z0-9-]*$ ]]; then
      echo "deploy: target must be a plain hostname (letters, digits, hyphens)" >&2
      exit 1
    fi
    cfg=".#nixosConfigurations.{{target}}.config.teq.nixos.cachePull"
    if [[ "$(nix eval --json "$cfg.enable" 2>/dev/null)" != "true" ]]; then
      echo "deploy: {{target}} does not use cachePull; switch it directly instead" >&2
      exit 1
    fi
    server="$(nix eval --raw "$cfg.buildServer")"
    server="${server##*@}"
    if [[ "$(uname -n)" != "${server%%.*}" ]]; then
      echo "deploy: {{target}} pulls result-builds/{{target}} from $server, not from $(uname -n)." >&2
      echo "deploy: run this recipe on $server; a build here would never be seen by {{target}}." >&2
      exit 1
    fi
    attr=".#nixosConfigurations.{{target}}.config.system.build.toplevel"
    mkdir -p result-builds
    if [[ -t 1 ]] && command -v nom >/dev/null 2>&1; then
      nom build "$attr" --out-link "result-builds/{{target}}"
    else
      nix build "$attr" --out-link "result-builds/{{target}}"
    fi
    ssh -t "{{target}}" sudo systemctl start cache-pull
    ssh "{{target}}" journalctl -u cache-pull -n 3 --no-pager

health *args:
    flake-health {{args}}

dns action="preview":
    #!/usr/bin/env bash
    set -euo pipefail
    case "{{action}}" in
      check | preview | push | capture) ;;
      *) echo "dns: action must be check, preview, push or capture" >&2; exit 1 ;;
    esac
    nix build .#dns --out-link result-dns
    if [[ "{{action}}" == check ]]; then
      exec dnscontrol check --config result-dns/dnsconfig.js
    fi
    work="$(mktemp -d)"
    trap 'rm -rf "$work"' EXIT
    cp result-dns/dnsconfig.js result-dns/records.json "$work"
    decrypt() { (cd secrets && agenix -d "$1" -i ~/.ssh/age-pq.key); }
    decrypt dns-addresses.age >"$work/secrets.json"
    CLOUDFLARE_API_TOKEN="$(decrypt dnscontrol.age)"
    export CLOUDFLARE_API_TOKEN
    if [[ "{{action}}" == capture ]]; then
      exec dnscontrol get-zones --creds dns/creds.json --format=js cloudflare all
    fi
    args=(--config "$work/dnsconfig.js" --creds dns/creds.json)
    dnscontrol preview "${args[@]}"
    if [[ "{{action}}" == push ]]; then
      read -rp "push these changes? [y/N] " answer
      [[ "$answer" == y ]] && dnscontrol push "${args[@]}"
    fi
