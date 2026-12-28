#!/bin/bash

# The release commits MARKETING_VERSION to the protected base branch, which
# github.token cannot do: it takes a GitHub App with a bypass in the ruleset.
# Once the global git config knows the App, repokit sets its secrets and the
# bypass itself (07_ruleset.sh); only installing it on the repo is left.
app_known=false
if [[ -n "$(git config --global repokit.appId)" && -n "$(git config --global repokit.appClientId)" && -n "$(git config --global repokit.appPrivateKeyPath)" ]]; then
  app_known=true
fi

echo ""
echo "┌─ Next steps ────────────────────────────────────────────────────────────┐"
echo "│                                                                          │"
if [[ "$app_known" == true ]]; then
  echo "│  1. Install the GitHub App on the repo, unless it has All repositories: │"
  echo "│     https://github.com/settings/installations                           │"
  echo "│     Its secrets and the ruleset bypass are set from the git config.     │"
else
  echo "│  1. Create a GitHub App and install it on the repo:                     │"
  echo "│     https://github.com/settings/apps/new                                │"
  echo "│     Permissions: Contents (write), Metadata (read)                      │"
  echo "│                                                                          │"
  echo "│  2. Save the App for repokit, once per machine, then re-run repokit:    │"
  echo "│     git config --global repokit.appId <App ID, a number>                │"
  echo "│     git config --global repokit.appClientId <Client ID, Iv23…>          │"
  echo "│     git config --global repokit.appPrivateKeyPath <path to the .pem>    │"
  echo "│     repokit then sets the secrets and the ruleset bypass itself.        │"
fi
echo "│                                                                          │"
echo "│  Set repository variable RELEASE_IPA_NAME if the IPA name differs from │"
echo "│  the repository name. Edit scripts/altstore-entitlements.json for the  │"
echo "│  app's AltStore permissions; leave it empty when there are none.        │"
echo "│  Set ALTSTORE_FEED_REPO to owner/repo to dispatch feed updates.         │"
echo "│                                                                          │"
echo "└──────────────────────────────────────────────────────────────────────────┘"
