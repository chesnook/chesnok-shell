.pragma library
// eval ishlatmaydigan kalkulyator: + - * / % ^ ( ) sqrt sin cos tan ln log pi e
var FN = { sqrt: Math.sqrt, sin: Math.sin, cos: Math.cos, tan: Math.tan, abs: Math.abs,
    ln: Math.log, log: function (x) { return Math.log(x) / Math.LN10 } }
var CONST = { pi: Math.PI, e: Math.E }

function evaluate(input) {
    var src = input.toLowerCase().replace(/,/g, ".").replace(/[×х]/g, "*").replace(/÷/g, "/").replace(/\s+/g, "")
    var t = src.match(/\d+(\.\d*)?|\.\d+|[a-z]+|[-+*\/%^()]/g)
    if (!t || t.join("") !== src) return null
    // yolg'iz son yoki so'z hisob emas
    if (!/[-+*\/%^(]/.test(src.slice(1)) || !/\d|pi/.test(src)) return null
    var i = 0
    function fail() { throw 0 }
    function sum() {
        var v = product()
        while (t[i] === "+" || t[i] === "-") v = t[i++] === "+" ? v + product() : v - product()
        return v
    }
    function product() {
        var v = unary()
        while (t[i] === "*" || t[i] === "/" || t[i] === "%") {
            var op = t[i++], r = unary()
            v = op === "*" ? v * r : op === "/" ? v / r : v % r
        }
        return v
    }
    function unary() {
        if (t[i] === "-") { i++; return -unary() }
        if (t[i] === "+") { i++; return unary() }
        var v = atom()
        // "15%" foiz; "10%3" esa qoldiq
        while (t[i] === "%" && !/^(\d|\.|[a-z]|\()/.test(t[i + 1] || "")) { i++; v /= 100 }
        if (t[i] === "^") { i++; v = Math.pow(v, unary()) }
        return v
    }
    function atom() {
        var x = t[i++]
        if (x === undefined) fail()
        if (x === "(") { var v = sum(); if (t[i++] !== ")") fail(); return v }
        if (FN.hasOwnProperty(x)) { if (t[i] !== "(") fail(); return FN[x](atom()) }
        if (CONST.hasOwnProperty(x)) return CONST[x]
        var n = Number(x)
        if (isNaN(n)) fail()
        return n
    }
    try {
        var res = sum()
        if (i !== t.length || !isFinite(res)) return null
        return String(parseFloat(res.toPrecision(12)))
    } catch (err) { return null }
}
