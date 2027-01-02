// niri config (KDL) dan binds { } bloklarini o'qiydi
function parse(src) {
    const re = /\/\/[^\n]*|\/\*[\s\S]*?\*\/|\/-|r?(#+)"[\s\S]*?"\1|r"[^"]*"|"(?:\\[\s\S]|[^"\\])*"|[{};\n]|\\\r?\n|[^\s{};"\/]+|\//g
    const tok = (src.match(re) || []).filter(t => !/^(\/\/|\/\*|\\)/.test(t))
    const str = t => {
        const raw = t.match(/^r?(#*)"([\s\S]*)"\1$/)
        if (!raw) return t
        return t[0] === '"' ? raw[2].replace(/\\(["\\])/g, "$1") : raw[2]
    }
    let i = 0
    function nodes() {
        const out = []
        let cur = null, skip = false, prop = null
        const end = () => { cur = null; prop = null }
        while (i < tok.length) {
            const t = tok[i++]
            if (t === "}") break
            if (t === "\n" || t === ";") end()
            else if (t === "/-") skip = true
            else if (t === "{") {
                const kids = nodes()
                if (!skip && cur) cur.kids = kids
                skip = false
            } else if (!cur) {
                cur = { name: str(t), args: [], props: {}, kids: [] }
                if (!skip) out.push(cur)
                skip = false
            } else if (skip) skip = false
            else if (prop) { cur.props[prop] = str(t); prop = null }
            else if (/^[\w-]+=/.test(t)) {
                const eq = t.indexOf("=")
                if (eq === t.length - 1) prop = t.slice(0, eq)
                else cur.props[t.slice(0, eq)] = t.slice(eq + 1)
            } else cur.args.push(str(t))
        }
        return out
    }
    return nodes()
}

const ours = {
    "power toggle": "Quvvat menyusi", "lock lock": "Qulflash", "clipboard toggle": "Clipboard tarixi",
    "wallpaper toggle": "Fon rasmi", "emoji toggle": "Emoji", "settings toggle": "Sozlamalar",
    "record toggle": "Ekran yozish", "shot region": "Skrinshot", "keys toggle": "Tugmalar ro'yxati"
}

// [{ key, title, cmd }]; bir tugma qayta yozilsa oxirgisi qoladi
function binds(src) {
    const map = {}
    for (const block of parse(src).filter(n => n.name === "binds")) {
        for (const b of block.kids) {
            const a = b.kids[0]
            if (!a) continue
            const cmd = [a.name].concat(a.args).join(" ")
            const call = cmd.match(/chesnok-shell ipc call (\w+ \w+)/)
            let title = b.props["hotkey-overlay-title"]
            if (!title || title === "null")
                title = call && ours[call[1]] ? ours[call[1]]
                    : /^spawn/.test(a.name) ? a.args.join(" ")
                    : cmd.replace(/-/g, " ")
            map[b.name.toLowerCase()] = { key: b.name.split("+").join(" + "), title: title, cmd: cmd }
        }
    }
    return Object.keys(map).map(k => map[k])
}
