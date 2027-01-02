#!/usr/bin/env bash
# Shu papkani GitHub'ga ochiq (public) repo qilib chiqaradi.
# Token so'raladi, hech qaysi faylga yozilmaydi.
set -euo pipefail
SRC=$(cd "$(dirname "$0")/.." && pwd)
for c in git curl; do command -v $c >/dev/null || { echo "$c kerak: sudo xbps-install $c"; exit 1; }; done

read -rsp "GitHub token (yangi): " TOKEN; echo
read -rp  "Repo nomi [chesnok-shell]: " REPO; REPO=${REPO:-chesnok-shell}

api() { # usul yo'l [json]
    printf 'Authorization: Bearer %s\n' "$TOKEN" |
        curl -sS -H @- -X "$1" "https://api.github.com$2" ${3:+-d "$3"}
}
USER_NAME=$(api GET /user | sed -nE 's/^  "login": "([^"]+)".*/\1/p')
[[ $USER_NAME ]] || { echo "Token ishlamadi"; exit 1; }

info=$(api GET "/repos/$USER_NAME/$REPO")
if grep -q '"full_name"' <<< "$info"; then
    if grep -qE '^  "private": true' <<< "$info"; then
        read -rp "Repo yopiq. Ochiq qilinsinmi? Eski tarixi ham ko'rinadi. (ha/yo'q): " a
        [[ $a == ha ]] || exit 1
        api PATCH "/repos/$USER_NAME/$REPO" '{"private":false}' >/dev/null
    fi
elif grep -q '"Not Found"' <<< "$info"; then
    api POST /user/repos "{\"name\":\"$REPO\",\"private\":false,\"description\":\"Quickshell shell for niri on Void Linux\"}" |
        grep -q '"full_name"' || { echo "Repo yaratilmadi (token huquqini tekshiring)"; exit 1; }
else
    echo "GitHub javobi tushunarsiz:"; echo "$info"; exit 1
fi

TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
printf '#!/bin/sh\ncase "$1" in Username*) echo x-access-token;; *) printf "%%s\\n" "$GH_TOKEN";; esac\n' > "$TMP/askpass"
chmod +x "$TMP/askpass"
export GH_TOKEN=$TOKEN GIT_ASKPASS=$TMP/askpass GIT_TERMINAL_PROMPT=0
git -c credential.helper= clone -q "https://github.com/$USER_NAME/$REPO.git" "$TMP/repo"
cd "$TMP/repo"

if [[ -n $(git ls-files) ]]; then
    echo "Repo'da hozir bor fayllar:"; git ls-files
    read -rp "Hammasi o'chirilib, o'rniga shell qo'yilsinmi? (ha/yo'q): " a
    [[ $a == ha ]] || exit 1
    git rm -rqf .
fi
tar -C "$SRC" --exclude=.git --exclude="*.zip" --exclude="*.bak-*" -cf - . | tar -xmf -
if grep -rIqE 'gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}' --exclude-dir=.git .; then
    echo "Fayllar ichida token bor, chiqarilmadi"; exit 1
fi
git config user.name  >/dev/null || git config user.name "$USER_NAME"
git config user.email >/dev/null || git config user.email "$USER_NAME@users.noreply.github.com"
git add -A
git diff --cached --quiet && { echo "O'zgarish yo'q"; exit 0; }
git commit -qm "chesnok-shell: Quickshell shell for niri on Void Linux"
git -c credential.helper= push -q origin HEAD
echo "Tayyor: https://github.com/$USER_NAME/$REPO"
