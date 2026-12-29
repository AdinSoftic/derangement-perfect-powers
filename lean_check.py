#!/usr/bin/env python3
"""lean_check.py - one command that runs Lean on DerangementPowers.lean and says pass or fail.

The check passes only if all of the following hold.

About the text of the Lean file, comments left out:
  1. the last lines of the file, and no other lines, are commands `#print axioms <name>`, and
     they stand outside every namespace and section;
  2. the names include the theorems of the README (the list REQUIRED below);
  3. the file imports only Mathlib, sets no option outside OPTIONS, and contains no string and
     none of the constructs in FORBIDDEN.
About the run of `lake env lean DerangementPowers.lean`:
  4. Lean ends with exit code 0;
  5. Lean prints nothing besides axiom reports: no error, no warning, no other message;
  6. the reports match the commands one to one, in the order of the file;
  7. no report lists an axiom other than propext, Classical.choice and Quot.sound.

Why 1 and 3 are needed.  Lean prints the names of axioms relative to the namespace in which the
command stands, so inside a namespace `Foo` an axiom `Foo.propext` is reported as `propext`.  A
file can also print a line that looks like a report, hide a report, or switch the kernel check
off with an option.  Then a clean list of reports would mean nothing.

What a PASS does not say.  The script reads the text of the file with simple patterns and the
text that Lean printed.  It does not read the proofs, and it does not compare the statements
with the README: that is for the reader.  Conditions 1 to 3 catch mistakes; they are no
protection against a file that was written to deceive.

usage:  python3 lean_check.py [--project DIR] [--timeout SECONDS]
            DIR is a Lean project with Mathlib (Lean 4.33.1); default: the current directory.
            The run takes about 6 minutes and 12 GB of memory.  After three first lines it
            prints nothing until Lean has ended.
        python3 lean_check.py selftest
            tests the decisions on prepared inputs, most of them damaged; takes no time and
            needs no Lean.

Credits.  Deciding the axiom reports by program instead of by eye: check.py of
github.com/hzyhhzy/large-cardinal-research (MIT licence).  Allowing only a short list of
options: tools/lint.py of github.com/lefttosolve2/open-math-agents.  The code of this script was
written for this repository.
"""
import argparse
import hashlib
import os
import re
import signal
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
LEAN_FILE = HERE / "DerangementPowers.lean"
ALLOWED = {"propext", "Classical.choice", "Quot.sound"}

# The theorems of the README, by the Lean names that its section "What the statements rest on" gives.
REQUIRED = [
    "DerangementPowers.not_perfect_power_le_two_pow_twenty",                # Theorem 1
    "DerangementPowers.not_perfect_power_le_two_pow_forty",                 # Theorem 2
    "DerangementPowers.main_statement",                                     # Theorem 3
    "DerangementPowers.perfect_power_requires_new_prime",                   # Theorem 4, first statement
    "DerangementPowers.perfect_power_requires_prime_above_two_pow_forty",   # Theorem 4, second statement
    "DerangementPowers.not_pow_of_small_prime_factor",                      # Theorem 5
]

# Options that the file may set.  Any other option could change what is checked or printed;
# `debug.skipKernelTC true`, for one, switches the kernel check off.
OPTIONS = {"Elab.async", "maxRecDepth", "maxHeartbeats", "synthInstance.maxHeartbeats", "synthInstance.maxSize"}

# Constructs that must not occur outside comments, each with the reason.
FORBIDDEN = [
    (r"\baxiom\b", "declares an axiom"),
    (r"#(?!print axioms\b)[A-Za-z_]\w*", "a command that can print or hide messages or end the check early"),
    (r"\b(?:elab|macro)\w*|\bsyntax\b|\bdeclare_syntax_cat\b", "can replace a command of Lean, `#print axioms` included"),
    (r"\brun_\w+|\bby_elab\b|\b(?:builtin_)?initialize\b", "runs code while Lean reads the file"),
]

COMMAND = re.compile(r"#print axioms[ \t]+(\S+)[ \t]*")
REPORT = re.compile(
    r"'(\S+)' (?:depends on axioms:\s*\[([^\]]*)\]|(does not depend on any axioms))")


def code_of(text):
    """The text with every comment replaced by blanks; line breaks stay, so line numbers stay."""
    out, depth, i, n = [], 0, 0, len(text)
    while i < n:
        two = text[i:i + 2]
        if depth:
            if two == "/-":
                depth, i = depth + 1, i + 2
            elif two == "-/":
                depth, i = depth - 1, i + 2
            else:
                out.append("\n" if text[i] == "\n" else " ")
                i += 1
        elif two == "/-":
            depth, i = 1, i + 2
        elif two == "--":
            while i < n and text[i] != "\n":
                i += 1
        else:
            out.append(text[i])
            i += 1
    return "".join(out)


def names_in_source(text):
    """The names of the lines `#print axioms <name>` outside comments, in the order of the file."""
    return [m.group(1) for line in code_of(text).splitlines() for m in [COMMAND.fullmatch(line)] if m]


def source_problems(text, required=REQUIRED):
    """Return the reasons why the text of the Lean file does not have the expected form (empty = it has)."""
    problems = []
    code = code_of(text)
    lines = code.splitlines()
    if '"' in code:
        problems.append("the file contains a string; this script reads only files without strings, "
                        "because a string can hold the signs that start a comment")
    for number, line in enumerate(lines, 1):
        for pattern, reason in FORBIDDEN:
            for m in re.finditer(pattern, line):
                problems.append(f"line {number}: `{m.group(0)}` ({reason})")
        for m in re.finditer(r"\bset_option\b\s*(\S*)", line):
            if m.group(1) not in OPTIONS:
                problems.append(f"line {number}: `set_option {m.group(1)}` (not in the list of options that the file may set)")
        m = re.match(r"\s*import\s+(\S+)", line)
        if m and not (m.group(1) == "Mathlib" or m.group(1).startswith("Mathlib.")):
            problems.append(f"line {number}: `import {m.group(1)}` (the file may import only Mathlib)")
    commands = [i for i, line in enumerate(lines) if COMMAND.fullmatch(line)]
    if code.count("#print axioms") != len(commands):
        problems.append("a `#print axioms` command is not alone on its line, or does not start the line, "
                        "or names something with a space in it")
    if not commands:
        problems.append("the file contains no line `#print axioms <name>`")
        return problems
    first = commands[0]
    for i in range(first, len(lines)):
        if lines[i].strip() and i not in commands:
            problems.append(f"line {i + 1}: something other than a `#print axioms` command follows the first one")
            break
    depth = 0
    for line in lines[:first]:
        if re.match(r"\s*(?:namespace\b|(?:noncomputable\s+)?section\b|mutual\b)", line):
            depth += 1
        elif re.match(r"\s*end\b", line):
            depth -= 1
    if depth != 0:
        problems.append("the `#print axioms` commands do not stand outside every namespace and section "
                        f"({depth} more opened than closed before them)")
    names = [COMMAND.fullmatch(lines[i]).group(1) for i in commands]
    missing = [name for name in required if name not in names]
    if missing:
        problems.append("no `#print axioms` command for: " + ", ".join(missing))
    return problems


def judge(names, output, returncode):
    """Return the reasons why the run does not pass (empty list = pass)."""
    problems = []
    if returncode != 0:
        problems.append(f"Lean ended with exit code {returncode}")
    other_text = [line.strip() for line in REPORT.sub("", output).splitlines() if line.strip()]
    for line in other_text[:5]:
        problems.append(f"Lean printed besides the axiom reports: {line[:160]}")
    if len(other_text) > 5:
        problems.append(f"... and {len(other_text) - 5} more such lines")
    reports = []
    for m in REPORT.finditer(output):
        axioms = set() if m.group(3) else {a.strip() for a in m.group(2).split(",") if a.strip()}
        reports.append((m.group(1), axioms))
    reported = [name for name, _ in reports]
    if not names:
        problems.append("the Lean file contains no `#print axioms` command")
    if reported != names:
        missing = [n for n in names if n not in reported]
        extra = [n for n in reported if n not in names]
        if missing:
            problems.append("no axiom report for: " + ", ".join(missing))
        if extra:
            problems.append("axiom report for a name that the file does not ask for: " + ", ".join(extra))
        if not missing and not extra:
            problems.append("the axiom reports do not match the commands one to one in the order of the file")
    for name, axioms in reports:
        other = axioms - ALLOWED
        if other:
            problems.append(f"{name} depends on: {', '.join(sorted(other))}")
    return problems


def run_lean(project, timeout):
    """Run Lean on the file.  Return (output, exit code), or (None, None) after the time limit."""
    proc = subprocess.Popen(["lake", "env", "lean", str(LEAN_FILE)], cwd=project, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, encoding="utf-8", errors="replace", start_new_session=True)
    output = None
    try:
        output, _ = proc.communicate(timeout=timeout)
    except subprocess.TimeoutExpired:
        pass
    finally:
        if output is None:
            # lake starts Lean as a process of its own: stop both, so that no Lean is left running
            try:
                os.killpg(proc.pid, signal.SIGKILL)
            except (ProcessLookupError, AttributeError):
                proc.kill()
            proc.communicate()
    return (output, proc.returncode) if output is not None else (None, None)


def selftest():
    bad = 0

    def expect(label, got_pass, want_pass):
        nonlocal bad
        ok = got_pass == want_pass
        bad += not ok
        print(f"selftest: {label}: {'passes' if got_pass else 'fails'} ({'as it must' if ok else 'WRONG'})")

    # 1. the text of the Lean file
    head = "import Mathlib.Tactic\nset_option maxRecDepth 100000 in\nnamespace A\n"
    body = "/-- `#print axioms A.one` in a comment, with a \"string\" and the word axiom -/\ntheorem one : True := trivial\n"
    tail = "end A\n\n#print axioms A.one\n#print axioms A.two'  \n"
    good_source = head + body + "theorem two' : True := trivial -- #eval 1\n" + tail
    expect("source: names are read, comments are not",
           names_in_source(good_source) == ["A.one", "A.two'"], True)
    sources = [
        ("source: correct form", good_source, True),
        ("source: commands inside the namespace", good_source.replace("end A\n\n", "\n") + "end A\n", False),
        ("source: a required name without command", good_source.replace("#print axioms A.one\n", ""), False),
        ("source: no command at all", head + body + "end A\n", False),
        ("source: an axiom", good_source.replace("theorem one", "axiom cheat : False\ntheorem one"), False),
        ("source: #eval", good_source.replace("end A", "#eval 1\nend A"), False),
        ("source: #guard_msgs before a command",
         good_source.replace("#print axioms A.one", "#guard_msgs(drop info) in\n#print axioms A.one"), False),
        ("source: elab_rules", good_source.replace("theorem one", "elab_rules : command | `(x) => pure ()\ntheorem one"), False),
        ("source: run_tac in a proof", good_source.replace("trivial -- #eval 1", "by run_tac pure ()"), False),
        ("source: the option that switches the kernel check off",
         good_source.replace("namespace A", "set_option debug.skipKernelTC true\nnamespace A"), False),
        ("source: a string", good_source.replace("theorem one : True", 'theorem one : "a" = "a" ∨ True'), False),
        ("source: an import outside Mathlib", "import Helper\n" + good_source, False),
        ("source: an indented command", good_source.replace("#print axioms A.one", "  #print axioms A.one"), False),
        ("source: a command for a name with a space", good_source + "#print axioms «my name»\n", False),
        ("source: a theorem after the commands", good_source + "theorem three : True := trivial\n", False),
        ("source: a command in a block comment and its copy below it",
         good_source.replace("#print axioms A.one", "/-\n#print axioms A.one\n-/\n#print axioms A.one"), True),
    ]
    for label, source, want_pass in sources:
        expect(label, not source_problems(source, required=["A.one"]), want_pass)

    # 2. what Lean printed
    names = ["A.one'", "A.two", "A.error"]
    one = "'A.one'' depends on axioms: [propext, Classical.choice, Quot.sound]\n"
    two = "'A.two' depends on axioms: [propext,\n Classical.choice,\n Quot.sound]\n"
    three = "'A.error' does not depend on any axioms\n"
    good = one + two + three
    standard = "[propext, Classical.choice, Quot.sound]"
    runs = [
        ("output: correct (a primed name, a wrapped report, a name with the word error)", good, 0, True),
        ("output: exit code 1", good, 1, False),
        ("output: one report missing", one + two, 0, False),
        ("output: none at all, exit code 137", "", 137, False),
        ("output: a report cut off", one + two + three + "'A.four' depends on axioms: [propext,\n", 0, False),
        ("output: sorryAx", good.replace(standard, "[sorryAx]"), 0, False),
        ("output: the axiom of native_decide", good.replace(standard, "[nd._native.native_decide.ax_1_1]"), 0, False),
        ("output: a further axiom on a continuation line", good.replace(" Quot.sound]", " Quot.sound,\n A.cheat]"), 0, False),
        ("output: Foo.propext", good.replace(standard, "[Foo.propext, Classical.choice, Quot.sound]"), 0, False),
        ("output: _root_.propext", good.replace(standard, "[_root_.propext, Classical.choice, Quot.sound]"), 0, False),
        ("output: choice without Classical", good.replace(standard, "[propext, choice, Quot.sound]"), 0, False),
        ("output: an error", "x.lean:3:14: error(lean.unknownIdentifier): Unknown constant `A.one'`\n" + two + three, 1, False),
        ("output: an error with exit code 0", good + "x.lean:3:14: error: unsolved goals\n", 0, False),
        ("output: the warning for sorry", "x.lean:1:8: warning: declaration uses `sorry`\n" + good, 0, False),
        ("output: another warning", "x.lean:3:20: warning: `old` has been deprecated: use `trivial`\n" + good, 0, False),
        ("output: a warning of lake", "warning: manifest out of date\n" + good, 0, False),
        ("output: a PANIC line", "PANIC at f x.lean:2:7: something went wrong\n" + good, 0, False),
        ("output: another message between the reports", one + "5\n" + two + three, 0, False),
        ("output: reports in another order", three + two + one, 0, False),
        ("output: one report twice", good + one, 0, False),
        ("output: a report for a name that the file does not ask for", good + "'A.four' depends on axioms: [propext]\n", 0, False),
        ("output: a report for a name with a space", good + "'«my name»' depends on axioms: [propext]\n", 0, False),
    ]
    for label, output, code, want_pass in runs:
        expect(label, not judge(names, output, code), want_pass)
    expect("output: a file without commands", not judge([], "", 0), False)

    print(f"selftest: {len(sources) + len(runs) + 2} prepared inputs, {bad} wrong decisions")
    return bad == 0


def main():
    if len(sys.argv) == 2 and sys.argv[1] == "selftest":
        sys.exit(0 if selftest() else 1)
    parser = argparse.ArgumentParser(description="Run Lean on DerangementPowers.lean and decide pass or fail.")
    parser.add_argument("--project", default=".", help="a Lean project with Mathlib (default: current directory)")
    parser.add_argument("--timeout", type=int, default=3600, help="seconds (default 3600)")
    args = parser.parse_args()

    data = LEAN_FILE.read_bytes()
    text = data.decode("utf-8")
    names = names_in_source(text)
    print(f"file sha256 {hashlib.sha256(data).hexdigest()}")
    print(f"{len(names)} `#print axioms` commands in the file", flush=True)
    problems = source_problems(text)
    if problems:
        for p in problems:
            print("FAIL (Lean file, before any run): " + p)
        sys.exit(1)
    try:
        version = subprocess.run(["lake", "env", "lean", "--version"], cwd=args.project, stdout=subprocess.PIPE,
                                 stderr=subprocess.STDOUT, encoding="utf-8", errors="replace")
    except (FileNotFoundError, NotADirectoryError) as err:
        print(f"FAIL: could not start `lake` in {args.project}: {err}")
        sys.exit(1)
    print(version.stdout.strip(), flush=True)
    start = time.time()
    output, returncode = run_lean(args.project, args.timeout)
    if output is None:
        print(f"FAIL: Lean did not end within {args.timeout} seconds and was stopped")
        sys.exit(1)
    print(output, end="" if output.endswith("\n") else "\n")
    print(f"Lean ran {time.time() - start:.0f} seconds, exit code {returncode}")
    problems = judge(names, output, returncode)
    if problems:
        for p in problems:
            print("FAIL: " + p)
        sys.exit(1)
    print(f"PASS: the file has the expected form; Lean printed nothing besides {len(names)} axiom reports, "
          f"one for each command and in their order, the {len(REQUIRED)} theorems of the README among them; "
          f"no axiom other than {', '.join(sorted(ALLOWED))}")


if __name__ == "__main__":
    main()
