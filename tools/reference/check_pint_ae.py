"""Validate PINT AE XML files with the official PINT AE schematron (Saxon-HE via saxonche).

    pip install saxonche
    python3 -I tools/reference/check_pint_ae.py <pint-ae-resources folder> file.xml [...]

The resources folder is the unzipped pint-ae-resources-dev.zip (it holds trn-invoice and
trn-creditnote). Exit code 1 when any fatal assertion fails.
"""
import os
import re
import sys

from saxonche import PySaxonProcessor

RULESETS = ("PINT-UBL-validation-preprocessed.xslt", "PINT-jurisdiction-aligned-rules.xslt")


def main():
    resources, files = sys.argv[1], sys.argv[2:]
    failed = 0
    with PySaxonProcessor(license=False) as proc:
        compiled = {}
        for path in files:
            with open(path, encoding="utf-8") as f:
                kind = "trn-creditnote" if "<CreditNote" in f.read(2000) else "trn-invoice"
            for ruleset in RULESETS:
                key = (kind, ruleset)
                if key not in compiled:
                    xslt = os.path.join(resources, kind, "schematron", ruleset)
                    compiled[key] = proc.new_xslt30_processor().compile_stylesheet(stylesheet_file=xslt)
                out = compiled[key].transform_to_string(source_file=os.path.abspath(path))
                for fa in re.findall(r"<svrl:failed-assert\b(.*?)</svrl:failed-assert>", out, re.S):
                    flag = re.search(r'\bflag="([^"]*)"', fa)
                    rid = re.search(r'\bid="([^"]*)"', fa)
                    text = re.search(r"<svrl:text>(.*?)</svrl:text>", fa, re.S)
                    flag = flag.group(1) if flag else "?"
                    if flag == "fatal":
                        failed += 1
                    print(f"{path}: {flag} {rid.group(1) if rid else '?'} {re.sub(r'\s+', ' ', text.group(1)) if text else ''}")
            print(f"{path}: checked")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
