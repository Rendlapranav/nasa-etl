# Cross-check the checked-in Q1 export independently, using GNU awk on the
# checksum-verified official traces. The first file is the unquoted Q1 CSV.
BEGIN {
    split("Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec", names)
    for (i = 1; i <= 12; i++) month[names[i]] = i
}
ARGIND == 1 {
    if (FNR == 1) next
    split($0, col, ",")
    if (col[1] != "mongo" && col[1] != "hive") next
    key = col[5] "," col[6]
    requests[col[1], key] += col[7]
    bytes[col[1], key] += col[8]
    keys[key] = 1
    next
}
match($0, /^[^ ]+ [^ ]+ [^ ]+ \[([0-9]{2})\/([A-Za-z]{3})\/([0-9]{4}):[0-9:]{8} [+-][0-9]{4}\] "[A-Z]+ [^"]*" ([0-9]{3})( ([0-9]{1,15}|-))? *$/, field) {
    key = sprintf("%04d-%02d-%02d,%s", field[3], month[field[2]], field[1], field[4])
    actual_count[key]++
    actual_bytes[key] += field[6] + 0
    keys[key] = 1
}
END {
    split("mongo hive", engines)
    for (key in keys) {
        for (i = 1; i <= 2; i++) {
            engine = engines[i]
            if (requests[engine, key] != actual_count[key] || bytes[engine, key] != actual_bytes[key]) {
                print "Q1 mismatch", engine, key > "/dev/stderr"
                failed = 1
            }
        }
        records += actual_count[key]
        total += actual_bytes[key]
    }
    if (failed || !records) exit 1
    printf "PASS: %d date/status groups, %d requests, %.0f bytes match both exports.\n", length(keys), records, total
}
