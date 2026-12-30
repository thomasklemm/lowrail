#!/usr/bin/env bash
# Two edit forms and two forms without a model in Chromium with Trix: what each editor shows and each form submits.
# usage: browser.sh RAILS_TREE TRIX_JS
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); page=$(mktemp --suffix=.html); trap 'rm -f "$page"' EXIT
(cd "$1/actiontext" && bundle exec ruby -W0 -Ilib:test "$here/page.rb" "$page" "$2" >/dev/null 2>&1)
export AGENT_BROWSER_SESSION=trix-$$
agent-browser open "file://$page" >/dev/null; sleep 1
agent-browser eval '(() => { const f = i => document.getElementById(i), ed = i => f(i).querySelector("trix-editor"), val = i => new FormData(f(i)).get(i.startsWith("edit") ? "message[content]" : "comment[content]");
const ids = ["edit0","edit1","new0","new1"]; const shown = ids.map(i => i + " shows " + JSON.stringify(ed(i).editor.getDocument().toString().trim()));
ed("edit1").editor.insertString("TYPED2 "); ed("new1").editor.insertString("TYPEDNEW2 ");
return [...shown, ...ids.map(i => i + " submits " + val(i))].join("\n") })()' | ruby -rjson -e 'puts JSON.parse(STDIN.read)'
agent-browser close >/dev/null
