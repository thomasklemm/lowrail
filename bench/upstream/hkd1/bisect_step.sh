out=$(TREES=r-bisect TAIL=3 bash /home/user/workspace/repo/.amp/in/orb-backup/deadlock/run.sh /home/user/workspace/repo/.amp/in/orb-backup/hook/first_use.rb once sti 60 2>&1)
echo "$(git rev-parse --short HEAD) $(git log -1 --format=%cs) $(echo "$out" | tail -n +2 | tail -1 | cut -c1-150)" >> /tmp/bisect-steps.log
case "$out" in *BLOCKED*) exit 1;; *"no block"*) exit 0;; *) exit 125;; esac
