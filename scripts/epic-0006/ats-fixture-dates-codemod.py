#!/usr/bin/env python3
"""EPIC-0006 test codemod: pre-epic MSW ATS fixtures gain the date field their real API sends
(Lever createdAt epoch ms, Greenhouse first_published ISO), set to 2026-10-01 (within 60 days of every affected test clock), so
the postings stay visible under AC-5.5 as real ATS postings are. Idempotent.
Rerun: python3 scripts/epic-0006/ats-fixture-dates-codemod.py"""
import pathlib, re
ROOT = pathlib.Path(__file__).resolve().parents[2] / "apps/api/test"
FILES = ["criteria-evaluation.int-spec.ts", "discovery.int-spec.ts", "shared-prefilter.int-spec.ts", "stack-posts-races.int-spec.ts"]
# Lever: `hostedUrl: <expr>,` inside a JSON object literal, not already dated.
# Values are a variable, a string or a template literal with no nested `${...,` (one such line was fixed by hand).
LEVER = re.compile(r'(hostedUrl: (?:`[^`]*`|"[^"]*"|[\w.]+))(,|\s*})')
GREENHOUSE = re.compile(r'(absolute_url: (?:`[^`]*`|"[^"]*"|[\w.]+))(,|\s*})')
for name in FILES:
    path = ROOT / name
    text = path.read_text()
    out = []
    for line in text.split("\n"):
        if "hostedUrl:" in line and "createdAt" not in line:
            line = LEVER.sub(lambda m: f"{m.group(1)}, createdAt: FIXTURE_POSTED_MS{m.group(2)}", line)
        if "absolute_url:" in line and "first_published" not in line:
            line = GREENHOUSE.sub(lambda m: f"{m.group(1)}, first_published: FIXTURE_POSTED_ISO{m.group(2)}", line)
        out.append(line)
    new = "\n".join(out)
    names = [n for n in ("FIXTURE_POSTED_ISO", "FIXTURE_POSTED_MS") if n in new]
    if new != text and "posted-date-fixture.js" not in new:
        last = [m.end() for m in re.finditer(r'^import .*\n', new, re.M)][-1]
        new = new[:last] + 'import { ' + ", ".join(names) + ' } from "./support/posted-date-fixture.js"\n' + new[last:]
    if new != text:
        path.write_text(new)
        print(name, new.count("FIXTURE_POSTED_"))
