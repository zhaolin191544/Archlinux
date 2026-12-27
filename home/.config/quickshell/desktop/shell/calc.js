.pragma library
// Arithmetic for Spotlight. A small parser, so that typed text is never
// evaluated as code. Returns the result as text, or null.

const constants = { pi: Math.PI, e: Math.E };
const functions = {
    sqrt: Math.sqrt, sin: Math.sin, cos: Math.cos, tan: Math.tan, log: Math.log,
    log2: Math.log2, log10: Math.log10, abs: Math.abs, round: Math.round
};

function calculate(input) {
    const text = input.toLowerCase().replace(/×/g, "*").replace(/÷/g, "/").replace(/−/g, "-").replace(/\^/g, "**");
    if (!/\d/.test(text) || !/[-+*\/%(]/.test(text))
        return null;
    const tokens = text.match(/\d+\.?\d*|\.\d+|[a-z]+\d*|\*\*|\/\/|[-+*\/%()]|\S/g);
    let at = 0;
    const take = token => tokens[at] === token && ++at > 0;

    function sum() {
        let value = product();
        for (;;) {
            if (take("+")) value += product();
            else if (take("-")) value -= product();
            else return value;
        }
    }
    function product() {
        let value = signed();
        for (;;) {
            if (take("*")) value *= signed();
            else if (take("//")) value = Math.floor(value / signed());
            else if (take("/")) value /= signed();
            else if (take("%")) { const by = signed(); value -= by * Math.floor(value / by); }
            else return value;
        }
    }
    function signed() {
        return take("-") ? -signed() : take("+") ? signed() : power();
    }
    function power() {
        const base = atom();
        return take("**") ? Math.pow(base, signed()) : base;
    }
    function atom() {
        const token = tokens[at++] ?? "";
        if (/^[\d.]+$/.test(token))
            return Number(token);
        if (Object.prototype.hasOwnProperty.call(constants, token))
            return constants[token];
        const call = Object.prototype.hasOwnProperty.call(functions, token) ? functions[token] : null;
        if ((call && take("(")) || token === "(") {
            const value = sum();
            if (take(")"))
                return call ? call(value) : value;
        }
        throw new SyntaxError(token);
    }

    try {
        const value = sum();
        if (at !== tokens.length || !Number.isFinite(value))
            return null;
        return String(Number.isSafeInteger(value) ? value : Number(value.toPrecision(10)));
    } catch (error) {
        return null;
    }
}
