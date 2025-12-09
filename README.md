chmod +x find-alive-sub.sh

# Basic usage
./find-alive-sub.sh -f subs.txt -o alive.txt

# With custom timeout
./find-alive-sub.sh -f subs.txt -o alive.txt -t 1 -c 1

# DNS check only (no ping)
./find-alive-sub.sh -f subs.txt -d

# With HTTP check
./find-alive-sub.sh -f subs.txt -p
