#!/bin/bash

UPS_NAME="${UPS_NAME:-ups@localhost}"
# Hardcoded output dir, fuck it.
outdir="${UPS_OUTDIR:-/volume2/upsdata/nut}"

currentdate=$(date +%Y-%m-%d)
outfile="$outdir/$currentdate.csv"

# Probably don't need this error handling, as it'll just be echoed into the ether.
if ! ups_data=$(upsc "$UPS_NAME" 2>&1); then
    echo "Unable to collect UPS data: $ups_data" >&2
    exit 1
fi

declare -A ups
declare -a keys

while IFS= read -r line; do
    [[ "$line" == *:* ]] || continue

    key="${line%%:*}"
    value="${line#*:}"

    key="${key#"${key%%[![:space:]]*}"}"
    key="${key%"${key##*[![:space:]]}"}"
    value="${value#"${value%%[![:space:]]*}"}"
    value="${value%"${value##*[![:space:]]}"}"

    if [[ -z "${ups[$key]+present}" ]]; then
        keys+=("$key")
    fi
    ups["$key"]="$value"
done <<< "$ups_data"

csv_escape() {
    local value="$1"
    value="${value//\"/\"\"}"
    printf '"%s"' "$value"
}

if [[ ! -s "$outfile" ]]; then
    header="Time"
    for key in "${keys[@]}"; do
        header+=",$key"
    done
    printf '%s\n' "$header" > "$outfile"
fi

IFS= read -r header < "$outfile"
IFS=',' read -r -a columns <<< "$header"

row=$(printf '"%s"' "$(date +%H:%M:%S)")
for key in "${columns[@]:1}"; do
    row+=,
    row+="$(csv_escape "${ups[$key]:-}")"
done

echo "$row" >> "$outfile"
echo "Wrote UPS data to: $outfile"