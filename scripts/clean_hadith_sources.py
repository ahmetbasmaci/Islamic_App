import json
import re
from pathlib import Path

BANNED_PAT = re.compile(
    r"ألباني|الباني|الألباني|الالباني|ابن باز|بن باز|عثيمين|العثيمين|الفوزان|السلفي"
)


def clean_albani_phrases(text: str) -> str:
    # Remove grading clauses referencing Al-Albani cleanly while keeping classical narrator
    patterns = [
        r"\s*و(?:صححه|حسنه|صحّحه|حسّنه)\s+الألباني\s*",
        r"\s*و(?:صححه|حسنه|صحّحه|حسّنه)\s+الشيخ\s+الألباني\s*",
        r"\s*[،,؛\-—]?\s*(?:صححه|حسنه|صحّحه|حسّنه)\s+الألباني\s*",
        r"\s*\(?\s*للألباني\s*\)?\s*",
    ]
    out = text
    for p in patterns:
        out = re.sub(p, " ", out)
    out = re.sub(r"\s+([.،؛])", r"\1", out)
    out = re.sub(r"\s{2,}", " ", out).strip()
    return out


def clean_hadith_description(desc: str) -> str:
    if not BANNED_PAT.search(desc):
        return desc

    # Split into lines/footnotes and remove any line or trailing citation mentioning banned authors
    lines = desc.split("\n")
    kept = []
    for line in lines:
        if not BANNED_PAT.search(line):
            kept.append(line)
            continue

        # Try stripping just the trailing citation if the line starts with useful linguistic explanation
        cleaned = re.sub(
            r"(?:انظر\s*:?\s*)?(?:قاله\s+(?:الشيخ\s+)?)?(?:شرح\s+رياض\s+الصالحين\s+)?(?:لابن\s+عثيمين|ابن\s+عثيمين)[^\n]*",
            "",
            line,
        ).strip()
        cleaned = re.sub(
            r"(?:وللشيخ\s+|وقال\s+(?:العلامة\s+|الشيخ\s+)?|قال\s+(?:الشيخ\s+)?)?(?:عبد\s*العزيز\s+)?(?:بن\s+باز|ابن\s+باز|ابن\s+عثيمين)[^\n]*",
            "",
            cleaned,
        ).strip()
        cleaned = clean_albani_phrases(cleaned)
        # Drop if anything banned remains or only punctuation/number prefix remains
        if cleaned and not BANNED_PAT.search(cleaned) and len(re.sub(r"[\d\(\)\.\s\-:،]+", "", cleaned)) > 6:
            kept.append(cleaned)

    result = "\n".join(kept).strip()
    # Remove trailing separator dashes if footnote was removed
    result = re.sub(r"[\n\s]*ـ{4,}\s*$", "", result).strip()
    return result


def clean_json_recursive(obj):
    if isinstance(obj, str):
        if BANNED_PAT.search(obj):
            return clean_hadith_description(clean_albani_phrases(obj))
        return obj
    if isinstance(obj, list):
        return [clean_json_recursive(x) for x in obj]
    if isinstance(obj, dict):
        return {k: clean_json_recursive(v) for k, v in obj.items()}
    return obj


def main():
    for rel in [
        "assets/database/azkar/allazkar.json",
        "assets/database/hadith/allHadith.json",
    ]:
        path = Path(rel)
        data = json.loads(path.read_text(encoding="utf-8"))
        cleaned = clean_json_recursive(data)
        text_out = json.dumps(cleaned, ensure_ascii=False, indent=2) + "\n"
        remaining = BANNED_PAT.findall(text_out)
        assert not remaining, f"Still found {remaining} in {rel}"
        path.write_text(text_out, encoding="utf-8")
        print(f"Cleaned {rel}: 0 banned references remaining")

    for rel in [
        "lib/core/services/notification_scheduler.dart",
        "scripts/enrich_azkar_hisn_almuslim.py",
    ]:
        path = Path(rel)
        if not path.exists():
            continue
        lines = path.read_text(encoding="utf-8").splitlines(keepends=True)
        out_lines = []
        for line in lines:
            if BANNED_PAT.search(line):
                newline = "\n" if line.endswith("\n") else ""
                stripped = line.rstrip("\r\n")
                cleaned_line = clean_albani_phrases(stripped)
                # Preserve original leading indentation
                indent = line[: len(line) - len(line.lstrip(" "))]
                out_lines.append(indent + cleaned_line.lstrip(" ") + newline)
            else:
                out_lines.append(line)
        final_text = "".join(out_lines)
        remaining = BANNED_PAT.findall(final_text)
        assert not remaining, f"Still found {remaining} in {rel}"
        path.write_text(final_text, encoding="utf-8")
        print(f"Cleaned {rel}: 0 banned references remaining")


if __name__ == "__main__":
    main()
