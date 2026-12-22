[private]
default:
    @just --list

# all checks on all system types
[group("flake")]
check: format pre-commit
    nix flake check --all-systems

# pre-commit checks
[group("checks")]
pre-commit:
    pre-commit run --all-files

# update all flake inputs
[group("flake")]
update:
    nix flake update

# rotate all sops secrets
[group("secrets")]
rotate:
    fd "sops.yaml$" --exec sops rotate --in-place

# update all sops secrets
[group("secrets")]
update-keys:
    fd "sops.yaml$" --exec sops updatekeys --yes

# rebuild and switch nixos
[group("local")]
switch:
    nh os switch

# rebuild and set to next nixos boot
[group("local")]
boot:
    nh os boot

# deploy on remote host
[group("hosts")]
deploy host="all":
    #!/usr/bin/env bash
    if [[ {{ host }} == "all" ]]; then
      set -x
      deploy --skip-checks --rollback-succeeded false
    else
      set -x
      deploy --skip-checks .#{{ host }}
    fi

# test on remote host
[group("hosts")]
test host:
    deploy --skip-checks --test .#{{ host }}

# build and push to all hosts
[group("hosts")]
push:
    colmena apply push --evaluator streaming

# build all hosts
[group("hosts")]
build:
    colmena build --evaluator streaming

# remote unlock a host
[group("hosts")]
[no-exit-message]
unlock host:
    sops --decrypt --extract '["disk-encryption-key"]' modules/hosts/{{ host }}/{{ host }}.sops.yaml | ssh root@{{ host }} -p 22022 -o RequestTTY=force

alias fmt := format

# format repository
[group("repo")]
format:
    nix fmt

# add age identity file
[group("repo")]
add-identity file:
    nix run nixpkgs#git-agecrypt -- config add --identity {{ file }}

# clean repository
[group("repo")]
clean:
    unlink result 2>/dev/null || true
    rm ssh_*_key cache-*-key.pem nix-config.txt 2>/dev/null || true

# apply cloud
[group("terraform")]
apply:
    secretspec run -- nix run .#cloud.apply

# plan cloud
[group("terraform")]
plan:
    secretspec run -- nix run .#cloud.plan

# initialise opentofu
[group("terraform")]
init:
    secretspec run -- nix run .#cloud.init -- -upgrade
