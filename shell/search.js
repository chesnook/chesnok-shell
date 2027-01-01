.pragma library
// Launcher qidiruvi va reytingi

// rus klaviaturasida yozib yuborilgan inglizcha nom: "ашкуащч" -> "firefox"
var RU = "йцукенгшщзхъфывапролджэячсмитьбю"
var EN = "qwertyuiop[]asdfghjkl;'zxcvbnm,."
function fixLayout(s) {
    return s.split("").map(function (c) { var i = RU.indexOf(c); return i < 0 ? c : EN[i] }).join("")
}
function match(q, name, extra) {
    if (name === q) return 120
    if (name.indexOf(q) === 0) return 100
    if (name.split(/[\s\-_.]+/).some(function (w) { return w.indexOf(q) === 0 })) return 80
    if (name.indexOf(q) >= 0) return 60
    if (extra.indexOf(q) >= 0) return 40
    // harflar ketma-ketligi: "ffx" -> "firefox"
    if (q.length < 2 || name[0] !== q[0]) return 0
    var j = 0
    for (var i = 0; i < name.length && j < q.length; i++) if (name[i] === q[j]) j++
    return j === q.length ? 20 : 0
}
// tez-tez va yaqinda ochilgan dasturlar yuqorida
function bonus(u, now) {
    if (!u) return 0
    var days = Math.max(0, (now - u.last) / 86400000)
    return Math.min(40, 10 * Math.log(1 + u.count) / Math.LN2) + 10 / (1 + days)
}
function rank(apps, query, usage, now) {
    var q = query.trim().toLowerCase(), alt = fixLayout(q), out = []
    apps.forEach(function (a) {
        var name = (a.name || "").toLowerCase()
        var extra = ((a.genericName || "") + " " + (a.comment || "") + " " + Array.from(a.keywords || []).join(" ")).toLowerCase()
        var m = q ? Math.max(match(q, name, extra), alt !== q ? match(alt, name, extra) - 5 : 0) : 1
        if (m > 0) out.push({ app: a, s: m + bonus(usage[a.id], now) })
    })
    out.sort(function (x, y) { return y.s - x.s || x.app.name.localeCompare(y.app.name) })
    return out.map(function (o) { return o.app })
}
