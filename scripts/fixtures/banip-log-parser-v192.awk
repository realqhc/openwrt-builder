	function valid4(a, n, i, O) {
		n = split(a, O, ".")
		if (n != 4) return 0
		for (i = 1; i <= 4; i++) {
			if (O[i] !~ /^(25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9])$/) return 0
		}
		return 1
	}
	function valid6(a, dc, l, r, nl, nr, L, R, i) {
		if (a !~ /^[0-9a-f:]+$/ || a ~ /:::/) return 0
		dc = gsub(/::/, "&", a)
		if (dc > 1) return 0
		if (dc == 0) {
			if (split(a, L, ":") != 8) return 0
			for (i = 1; i <= 8; i++) {
				if (L[i] !~ /^[0-9a-f]{1,4}$/) return 0
			}
			return 1
		}
		l = substr(a, 1, index(a, "::") - 1)
		r = substr(a, index(a, "::") + 2)
		nl = (l == "") ? 0 : split(l, L, ":")
		nr = (r == "") ? 0 : split(r, R, ":")
		if (nl + nr > 7) return 0
		for (i = 1; i <= nl; i++) {
			if (L[i] !~ /^[0-9a-f]{1,4}$/) return 0
		}
		for (i = 1; i <= nr; i++) {
			if (R[i] !~ /^[0-9a-f]{1,4}$/) return 0
		}
		return 1
	}
			function valid_ip(c) {
				return (c ~ /\./) ? valid4(c) : valid6(tolower(c))
			}
			function pick_ip(s, mode, m, res, c, pre, post, last) {
				res = ""
				last = " "
				while (match(s, /([0-9]{1,3}\.){3}[0-9]{1,3}|([A-Fa-f0-9]{0,4}:){2,7}[A-Fa-f0-9]{0,4}/, m)) {
					c = m[0]
					pre = (RSTART > 1) ? substr(s, RSTART - 1, 1) : last
					last = substr(c, length(c), 1)
					post = substr(s, RSTART + RLENGTH, 2)
					s = substr(s, RSTART + RLENGTH)
					if (c ~ /^:[^:]/) {
						c = substr(c, 2)
						pre = ":"
					}
					if (c ~ /[^:]:$/) c = substr(c, 1, length(c) - 1)
					if (pre ~ /[A-Za-z0-9_]/ || post ~ /^[A-Za-z0-9_]/ || (c ~ /\./ && post ~ /^\.[0-9]/) || !valid_ip(c)) continue
					res = c
					if (mode == "first") break
				}
				return res
			}
			function anchor_for(line, k) { for (k = 1; k <= nterm; k++) if (line ~ pat[k]) return anc[k]; return "last" }
			BEGIN {
				unique = 0
				map = ENVIRON["ban_logterm_map"]
				n = split(map, recs, "\036")
				nterm = 0
				all_last = 1
				for (i = 1; i <= n; i++) {
					if (recs[i] == "") continue
					split(recs[i], f, "\037")
					nterm++
					anc[nterm] = f[1]
					pat[nterm] = f[2]
					if (f[1] != "last") all_last = 0
				}
			}
			{
				pos = all_last ? "last" : anchor_for($0)
				$0 = gensub(/(^|[^A-Fa-f0-9:])::[Ff]{4}:(([0-9]{1,3}\.){3}[0-9]{1,3})/, "\\1\\2", "g", $0)
				$0 = gensub(/\[AF_INET6?\]([^ ]+):[0-9]+/, " \\1", "g", $0)
				sub(/\]:[0-9]+/, "]", $0)
				gsub(/[<>[\]]/, "", $0)
				ip = ""
				proto = ""
				cand = pick_ip($0, pos)
				if (cand ~ /\./) {
					if (cand !~ /^127\./ && cand !~ /^0\./) {
						ip = cand
						proto = ".v4"
					}
				} else if (cand ~ /:/) {
					if (cand !~ /^[0:]*(:0*1)?$/) {
						ip = cand
						proto = ".v6"
					}
				}
				if (!ip) {
					next
				}
				cnt[ip]++
				if (cnt[ip] == 1) {
					unique++
					if (unique >= limit) {
						delete cnt
						unique = 0
						print "RESET"
						fflush()
					}
				}
				if (cnt[ip] == threshold) {
					print "BLOCK " ip " " proto
					fflush()
					delete cnt[ip]
					unique--
				}
			}
