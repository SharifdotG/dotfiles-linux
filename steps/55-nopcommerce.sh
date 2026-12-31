#!/usr/bin/env bash
# Set up .NET, file watch limits and SQL Server for nopCommerce
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

# Ubuntu's own dotnet packages stop at 10.0.1xx and have no .NET 9, while nopCommerce 5.00's
# global.json asks for 10.0.4xx. Microsoft's script has every version, side by side.
dotnet_dir="$HOME/.dotnet"
mapfile -t channels < <(read_list dotnet.txt)
for channel in "${channels[@]}"; do
  args=(--channel "$channel" --install-dir "$dotnet_dir" --no-path)
  # Only the newest SDK may replace the shared dotnet launcher; an older one can't start newer SDKs.
  [[ $channel == "${channels[-1]}" ]] || args+=(--skip-non-versioned-files)
  run_installer ".NET SDK $channel" https://dot.net/v1/dotnet-install.sh -- "${args[@]}"
done

# Lets programs started outside a terminal find it too.
if [[ $(cat /etc/dotnet/install_location 2>/dev/null || true) != "$dotnet_dir" ]]; then
  write_root /etc/dotnet/install_location <<<"$dotnet_dir"
fi

if ! cmp -s "$ROOT/etc/sysctl.d/60-dotnet.conf" /etc/sysctl.d/60-dotnet.conf; then
  info "Raising the file watch limits"
  write_root /etc/sysctl.d/60-dotnet.conf <"$ROOT/etc/sysctl.d/60-dotnet.conf"
  run sudo sysctl -q -p /etc/sysctl.d/60-dotnet.conf || warn "the file watch limits apply after a restart"
fi

# The password stays out of this public repo. SQL Server reads it once, when its data is first created.
sql_env="$HOME/.config/nopcommerce/mssql.env"
if [[ ! -e $sql_env ]]; then
  info "SQL Server password, saved in $sql_env"
  if [[ $DRY_RUN != 1 ]]; then
    mkdir -p "$(dirname "$sql_env")"
    (umask 077; printf 'MSSQL_SA_PASSWORD=%s\n' "${MSSQL_SA_PASSWORD:-Nop-$(openssl rand -hex 16)}" >"$sql_env")
  fi
fi
info "In a nopCommerce checkout run: nop run (see docs/nopcommerce.md)"
