#!/bin/bash
# ============================================================================
# One-command manual redeploy for portfolio.banschick.com
# ----------------------------------------------------------------------------
# Usage:  bash redeploy.sh        (needs rsync locally: Linux, macOS or WSL)
#
# Normally you don't need this: every push to master deploys through
# .github/workflows/deploy.yml. This does the same thing from your machine.
#
# 1. Builds the static export (out/)
# 2. rsyncs it IN PLACE into the site folder on the OVH server (Caddy serves it
#    via the Cloudflare Tunnel; never rm -rf the bind-mounted dir)
#
# The key ~/.ssh/portfolio_deploy is rsync-only: on the server it is pinned to
# rrsync rooted at /opt/banschick-toolset/sites/portfolio, so the remote path
# is "./" and plain ssh/scp commands with it are refused.
#
# To update content: edit src/data/content.ts (or drop a new public/resume.pdf),
# then run this script. No Caddy restart needed.
# ============================================================================
set -euo pipefail

KEY="$HOME/.ssh/portfolio_deploy"
HOST="deploy@vps-6cfd5b8f.vps.ovh.ca"
SSH="ssh -i $KEY -o IdentitiesOnly=yes -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o ConnectTimeout=20"

echo "==> Building static export..."
npm run build

echo "==> Syncing out/ to the server..."
rsync -rlptz --delete --stats -e "$SSH" out/ "$HOST:./" | grep -E "Number of (regular )?files|transferred" || true

echo "==> Verifying live site..."
code=$(curl -sS --max-time 25 -o /dev/null -w "%{http_code}" "https://portfolio.banschick.com/?v=$(date +%s)" || echo ERR)
echo "    https://portfolio.banschick.com -> HTTP $code"
[ "$code" = "200" ] || { echo "!! live site did not return 200"; exit 1; }
echo "==> Done."
