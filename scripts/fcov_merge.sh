#!/bin/bash
# fcov_merge.sh : add up functional coverage from every run in logs/
files=$(ls logs/fcov_*.txt 2>/dev/null)
[ -z "$files" ] && { echo "no coverage files in logs/ - run some tests first"; exit 1; }
echo "MERGED FUNCTIONAL COVERAGE ($(echo $files | wc -w) runs)"
awk '{ if (!($1 in h)) { n++; name[n] = $1 } h[$1] += $2 }
     END { c = 0
           for (i = 1; i <= n; i++) { k = name[i]
             printf "  %7d  %s%s\n", h[k], k, (h[k] == 0 ? "   <-- HOLE" : "")
             if (h[k] > 0) c++ }
           printf "  bins covered: %d / %d  (%d%%)\n", c, n, int(c * 100 / n) }' $files
