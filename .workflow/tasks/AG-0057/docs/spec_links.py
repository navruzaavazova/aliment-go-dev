#!/usr/bin/env python3
"""Ссылки между приложением и спекой (AG-0057, разовая миграция).

Запуск — только stdlib, `python3 -I`:

    python3 -I spec_links.py check   --side app  [--root <приложение>]
    python3 -I spec_links.py rewrite --side app  [--root <приложение>]
    python3 -I spec_links.py check   --side spec [--root <спека>] [--app-root <приложение>]
    python3 -I spec_links.py rewrite --side spec [--root <спека>] [--app-root <приложение>]

По умолчанию приложение — репозиторий, в котором лежит скрипт, спека — `../aliment-go-spec-private`.
Сканируются markdown-файлы из `git ls-files`; в приложении — без `.workflow/tasks/**`, `spec/**` и переехавших
каталогов (до удаления они ещё лежат в рабочей копии).
Ссылки внутри блоков кода и `inline code` не трогаются.

Сторона app: ссылка в переехавшие каталоги (`contract/`, `docs/api/`, `docs/backend/`, `docs/client/`,
`rules/`, `question_bank/`) — «мимо spec/»; `rewrite` делает её относительной ссылкой в `spec/…`
от файла-источника. `check` считает ссылки мимо `spec/` и битые (цели нет на диске).

Сторона spec: относительная ссылка за пределы переехавших каталогов ведёт в приложение; `rewrite` делает её
абсолютной `https://github.com/navruzaavazova/aliment-go-dev/{blob|tree}/staging/<путь>`. `check` считает такие
относительные ссылки, битые относительные и абсолютные ссылки на приложение, цели которых нет в рабочей копии
приложения.

Повторный `rewrite` ничего не меняет. Код выхода `check`: 0 — проблем нет, 1 — есть.
"""
from __future__ import annotations

import argparse
import os
import posixpath
import re
import subprocess
import sys
from collections import Counter
from dataclasses import dataclass
from pathlib import Path
from urllib.parse import unquote

MOVED = ('contract', 'docs/api', 'docs/backend', 'docs/client', 'rules', 'question_bank')
SPEC_ROOT_FILES = ('README.md',)  # свои файлы спеки в корне (AG-0057), не ссылки в приложение
APP_URL = 'https://github.com/navruzaavazova/aliment-go-dev'
APP_URL_RE = re.compile(re.escape(APP_URL) + r'/(?:blob|tree)/staging/([^#?]*)')
SCHEME_RE = re.compile(r'^[a-zA-Z][a-zA-Z0-9+.-]*:')
FENCE_RE = re.compile(r'^\s{0,3}(`{3,}|~{3,})')
REF_DEF_RE = re.compile(r'^\s{0,3}\[[^\]]+\]:\s*(<[^>]*>|\S+)')

SCRIPT_APP_ROOT = Path(__file__).resolve().parents[4]


@dataclass
class Link:
    file: str        # путь файла-источника от корня
    line: int        # номер строки, с 1
    start: int       # начало цели в строке
    end: int         # конец цели в строке
    target: str      # цель как в тексте (без <>)


def tracked_md(root: Path, side: str) -> list[str]:
    out = subprocess.run(['git', '-C', str(root), 'ls-files', '-z', '--', '*.md'],
                         check=True, capture_output=True).stdout.decode('utf-8')
    files = [f for f in out.split('\0') if f]
    if side == 'app':
        files = [f for f in files if not f.startswith('.workflow/tasks/') and not f.startswith('spec/')
                 and not in_moved(f)]
    return sorted(files)


def code_spans(line: str) -> list[tuple[int, int]]:
    spans = []
    i = 0
    while i < len(line):
        if line[i] == '`':
            j = i
            while j < len(line) and line[j] == '`':
                j += 1
            ticks = line[i:j]
            k = line.find(ticks, j)
            if k == -1:
                i = j
                continue
            spans.append((i, k + len(ticks)))
            i = k + len(ticks)
        else:
            i += 1
    return spans


def parse_target(line: str, pos: int) -> tuple[int, int, str] | None:
    """Цель ссылки, начиная с `pos` (сразу после `](`)."""
    if pos < len(line) and line[pos] == '<':
        end = line.find('>', pos + 1)
        if end == -1:
            return None
        return pos + 1, end, line[pos + 1:end]
    depth = 0
    i = pos
    while i < len(line):
        c = line[i]
        if c.isspace():
            break
        if c == '(':
            depth += 1
        elif c == ')':
            if depth == 0:
                break
            depth -= 1
        i += 1
    if i == pos:
        return None
    return pos, i, line[pos:i]


def find_links(root: Path, rel: str) -> list[Link]:
    text = (root / rel).read_text(encoding='utf-8')
    links: list[Link] = []
    fence: str | None = None
    for n, line in enumerate(text.split('\n'), start=1):
        m = FENCE_RE.match(line)
        if fence is not None:
            if m and m.group(1)[0] == fence[0] and len(m.group(1)) >= len(fence):
                fence = None
            continue
        if m:
            fence = m.group(1)
            continue
        spans = code_spans(line)

        def in_code(p: int) -> bool:
            return any(a <= p < b for a, b in spans)

        ref = REF_DEF_RE.match(line)
        if ref and not in_code(ref.start(1)):
            raw = ref.group(1)
            s = ref.start(1)
            if raw.startswith('<'):
                links.append(Link(rel, n, s + 1, s + len(raw) - 1, raw[1:-1]))
            else:
                links.append(Link(rel, n, s, s + len(raw), raw))
        for mm in re.finditer(r'\]\(', line):
            if in_code(mm.start()):
                continue
            t = parse_target(line, mm.end())
            if t is None:
                continue
            links.append(Link(rel, n, t[0], t[1], t[2]))
    return links


def split_anchor(target: str) -> tuple[str, str]:
    i = target.find('#')
    if i == -1:
        return target, ''
    return target[:i], target[i:]


def resolve(src: str, path: str) -> str:
    """Путь цели от корня репозитория (может начинаться с `..`)."""
    if path.startswith('/'):
        return posixpath.normpath(path.lstrip('/'))
    return posixpath.normpath(posixpath.join(posixpath.dirname(src), path))


def in_moved(path: str) -> bool:
    return any(path == m or path.startswith(m + '/') for m in MOVED)


def exists(root: Path, path: str) -> bool:
    if path == '..' or path.startswith('../'):
        return False
    return (root / unquote(path)).exists()


# ---------- сторона app ----------

def app_classify(root: Path, link: Link) -> tuple[str, str | None]:
    """(вид, новая цель). Вид: skip | old | spec | ok | broken."""
    target = link.target
    if not target or target.startswith('#') or SCHEME_RE.match(target):
        return 'skip', None
    path, anchor = split_anchor(target)
    if not path:
        return 'skip', None
    r = resolve(link.file, path)
    if in_moved(r):
        new = posixpath.relpath('spec/' + r, posixpath.dirname(link.file) or '.')
        if path.endswith('/') and not new.endswith('/'):
            new += '/'
        return 'old', new + anchor
    kind = 'spec' if r == 'spec' or r.startswith('spec/') else 'ok'
    if not exists(root, r):
        return 'broken', None
    return kind, None


# ---------- сторона spec ----------

def spec_classify(root: Path, app_root: Path, link: Link) -> tuple[str, str | None]:
    """(вид, новая цель). Вид: skip | outside | inside | app_abs | broken | app_abs_broken."""
    target = link.target
    m = APP_URL_RE.match(target)
    if m:
        return ('app_abs' if exists(app_root, m.group(1).rstrip('/')) else 'app_abs_broken'), None
    if not target or target.startswith('#') or SCHEME_RE.match(target):
        return 'skip', None
    path, anchor = split_anchor(target)
    if not path:
        return 'skip', None
    r = resolve(link.file, path)
    if in_moved(r) or r in SPEC_ROOT_FILES:
        return ('inside' if exists(root, r) else 'broken'), None
    if r == '..' or r.startswith('../') or r == '.':
        return 'broken', None
    kind = 'tree' if (app_root / unquote(r)).is_dir() or path.endswith('/') else 'blob'
    new = f'{APP_URL}/{kind}/staging/{r}' + ('/' if path.endswith('/') else '') + anchor
    return 'outside', new


# ---------- общий проход ----------

def run(args: argparse.Namespace) -> int:
    side = args.side
    if side == 'app':
        root = Path(args.root or SCRIPT_APP_ROOT).resolve()
        app_root = root
    else:
        app_root = Path(args.app_root or SCRIPT_APP_ROOT).resolve()
        root = Path(args.root or (app_root.parent / 'aliment-go-spec-private')).resolve()

    stats: Counter[str] = Counter()
    per_file: dict[str, Counter[str]] = {}
    problems: list[str] = []
    changed_files = 0

    for rel in tracked_md(root, side):
        links = find_links(root, rel)
        edits: dict[int, list[tuple[int, int, str]]] = {}
        for link in links:
            if side == 'app':
                kind, new = app_classify(root, link)
                rewrite_kind = 'old'
                bad = {'old': 'мимо spec/', 'broken': 'битая'}
            else:
                kind, new = spec_classify(root, app_root, link)
                rewrite_kind = 'outside'
                bad = {'outside': 'относительная в приложение', 'broken': 'битая',
                       'app_abs_broken': 'абсолютная на несуществующий путь приложения'}
            stats[kind] += 1
            per_file.setdefault(rel, Counter())[kind] += 1
            if args.mode == 'rewrite' and kind == rewrite_kind and new is not None:
                edits.setdefault(link.line, []).append((link.start, link.end, new))
            elif kind in bad and not (args.mode == 'rewrite' and kind == rewrite_kind):
                problems.append(f'{rel}:{link.line}: {bad[kind]}: {link.target}')
        if edits:
            path = root / rel
            lines = path.read_text(encoding='utf-8').split('\n')
            for n, items in edits.items():
                line = lines[n - 1]
                for s, e, new in sorted(items, reverse=True):
                    line = line[:s] + new + line[e:]
                lines[n - 1] = line
            path.write_text('\n'.join(lines), encoding='utf-8')
            changed_files += 1

    focus = ('old', 'spec', 'broken') if side == 'app' else ('outside', 'app_abs', 'app_abs_broken', 'broken')
    print(f'[{args.mode} --side {side}] корень: {root}')
    print('итого: ' + ', '.join(f'{k}={stats[k]}' for k in sorted(stats)))
    for rel in sorted(per_file):
        c = per_file[rel]
        if any(c[k] for k in focus):
            print(f'  {rel}: ' + ', '.join(f'{k}={c[k]}' for k in focus if c[k]))
    if args.mode == 'rewrite':
        key = 'old' if side == 'app' else 'outside'
        print(f'переписано ссылок: {stats[key]}, файлов: {changed_files}')
    if problems:
        print(f'проблем: {len(problems)}')
        for p in problems:
            print('  ' + p)
        return 1 if args.mode == 'check' else 0
    print('проблем: 0')
    return 0


def main() -> int:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument('mode', choices=('check', 'rewrite'))
    p.add_argument('--side', choices=('app', 'spec'), required=True)
    p.add_argument('--root', help='корень сканируемого репозитория')
    p.add_argument('--app-root', help='корень приложения (для --side spec)')
    return run(p.parse_args())


if __name__ == '__main__':
    sys.exit(main())
