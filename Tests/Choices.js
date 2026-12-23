// Appended to scripts/choose.js for the test run. Simulates answers, never opens a modal.
function run() {
    let cases = 0;
    for (const first of [-1, 0, 1, 2]) {
        for (const second of [-1, 0, 1]) {
            for (const en of [true, false]) {
                const answers = [first, second];
                const plan = interview((title, text, choices) => {
                    if (answers.length === 2 && (choices.length !== 3 || !choices.every(x => /[0-9]/.test(x))))
                        throw Error("Missing estimated budget");
                    return answers.shift();
                }, en);
                if ((first === -1 || second === -1) !== !plan) throw Error("Cancel failed");
                if (first === -1 && answers.length !== 1) throw Error("Second question after cancel");
                if (plan && (plan.version !== 1 ||
                    ["classic", "create", "gift"][first] !== plan.mode ||
                    ["keep", "mountain"][second] !== plan.wallpaper)) throw Error("Choice mismatch");
                cases++;
            }
        }
    }
    return "PASS " + cases + " bilingual choice and cancellation cases";
}
