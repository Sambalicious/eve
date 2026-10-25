#!/usr/bin/env python3
"""EPIC-0006 test codemod: Job criteria PUT bodies and JobCriteriaService.save calls gain the two
required v1.18.0 fields at their migrated defaults, so existing EPIC-0004 tests keep their meaning.
Rerun: python3 scripts/epic-0006/criteria-body-codemod.py (idempotent)."""
import pathlib, re
ROOT = pathlib.Path(__file__).resolve().parents[2] / "apps/api/test"
SPREAD = "...ROLE_RELEVANCE_DEFAULTS, "
IMPORT = 'import { ROLE_RELEVANCE_DEFAULTS } from "./support/job-criteria-body.js"\n'
# `{ minCoreMatchPercent...` object literals passed to .send( or .save( on a Job criteria call line.
PATTERN = re.compile(r'((?:JOB_CRITERIA_PATH\)|job-criteria"\)|JobCriteriaService\)|who\.put\(JOB_CRITERIA_PATH\)|call)[^\n]*?\.(?:send|save)\(\{ )(minCoreMatchPercent)')
for path in sorted(ROOT.glob("*.ts")):
    text = path.read_text()
    new = PATTERN.sub(lambda m: m.group(1) + SPREAD + m.group(2), text)
    if new != text and IMPORT not in new:
        last = [m.end() for m in re.finditer(r'^import .*\n', new, re.M)][-1]
        new = new[:last] + IMPORT + new[last:]
    if new != text:
        path.write_text(new)
        print(path.name, text.count("minCoreMatchPercent"), new.count(SPREAD))
