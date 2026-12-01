#!/usr/bin/env python3
"""Build the bundled catalogue. Requires macOS Swift and pypinyin 0.55.0."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import unicodedata

from pypinyin import Style, pinyin

HERE = Path(__file__).resolve().parent
RESOURCES = HERE.parent / 'Packages/PoemSproutCore/Sources/PoemSproutCore/Resources'
UPSTREAM_REVISION = 'b8594f81a89752241442f2ce267d6f66f96704ee'
UPSTREAM_SHA256 = 'd77a145f7470da2ed2f79515944563c062ffc43fceda07f195a36ead66b7e5c7'
ORIGINAL_EDITIONS = {'little-pool': '诚斋集', 'garden-wall': '靖逸小稿传本'}


def rows(filename):
    return [line.split('|') for line in (HERE / filename).read_text(encoding='utf-8').splitlines()
            if line and not line.startswith('#')]


def simplified(text):
    command = ['swift', '-e', '''import Foundation
let text = String(decoding: FileHandle.standardInput.readDataToEndOfFile(), as: UTF8.self)
guard let han = text.applyingTransform(StringTransform("Traditional-Simplified"), reverse: false) else { exit(1) }
print(han, terminator: "")''']
    return subprocess.run(command, input=text, encoding='utf-8', check=True, capture_output=True).stdout


def flat_pinyin(text):
    return ''.join(char for char in unicodedata.normalize('NFD', text) if not unicodedata.combining(char))


def make_poem(poem_id, title, period, poet, verses, gloss, overrides):
    lines = []
    for verse in verses:
        sounds = [display[0] for display in pinyin(verse, style=Style.TONE)]
        if len(sounds) != len(verse):
            raise ValueError((poem_id, verse, sounds))
        for word, replacements in overrides.get(poem_id, {}).items():
            for match in re.finditer(re.escape(word), verse):
                for index, sound in replacements.items():
                    sounds[match.start() + int(index)] = sound
        if any(not re.fullmatch('[a-z]+', flat_pinyin(sound)) for sound in sounds):
            raise ValueError((poem_id, verse, sounds))
        lines.append({'text': verse, 'pinyin': sounds})
    return {'id': poem_id, 'title': title, 'author': f'{period} · {poet}', 'lines': lines, 'gloss': gloss}


def build(anthology):
    raw = anthology.read_bytes()
    if hashlib.sha256(raw).hexdigest() != UPSTREAM_SHA256:
        raise ValueError('The Tang anthology does not match the pinned source revision.')
    upstream = json.loads(simplified(raw.decode('utf-8')))
    overrides = json.loads((HERE / 'polyphone-overrides.json').read_text(encoding='utf-8'))
    reference = {}
    additional = []

    def add(poem_id, title, period, author, source, verses, gloss, number=None):
        reference[poem_id] = {'textEdition': source, 'recommendationNumber': number}
        additional.append(make_poem(poem_id, title, period, author, verses, gloss, overrides))

    for entry in rows('recommended-poems.tsv'):
        number, poem_id, *content = entry
        if not content:
            reference[poem_id] = {'textEdition': ORIGINAL_EDITIONS.get(poem_id, '全唐诗'), 'recommendationNumber': int(number)}
            continue
        title, period, author, source, verses, gloss = content
        add(poem_id, title, period, author, source, verses.split('/'), gloss, int(number))

    for poem_id in ('red-beans', 'meeting-li-guinian'):
        reference[poem_id] = {'textEdition': '全唐诗', 'recommendationNumber': None}
    for poem_id, title, period, author, source, verses, gloss in rows('further-reading.tsv'):
        add(poem_id, title, period, author, source, verses.split('/'), gloss)

    indexed = {str(i): item for i, item in enumerate(upstream)}
    text_variants = json.loads((HERE / 'tang-text-variants.json').read_text(encoding='utf-8'))
    for upstream_index, title, gloss in rows('tang-anthology-selection.tsv'):
        item = indexed[upstream_index]
        text = ''.join(item['paragraphs'])
        verses = [line for line in re.split(r'[^\u3400-\u9fff]+', text) if line]
        for before, after in text_variants.get(upstream_index, {}).items():
            if before not in verses:
                raise ValueError((upstream_index, before, verses))
            verses[verses.index(before)] = after
        add(f'tang-{upstream_index}', title, '唐', '佚名' if item['author'] == '不详' else item['author'],
            '唐诗三百首', verses, gloss)

    if len(reference) != 155 or len(additional) != 135:
        raise ValueError((len(reference), len(additional)))
    if sorted(item['recommendationNumber'] for item in reference.values() if item['recommendationNumber']) != list(range(1, 76)):
        raise ValueError('The education-ministry list must contain all 75 numbers exactly once.')
    if len({tuple(line['text'] for line in item['lines']) for item in additional}) != len(additional):
        raise ValueError('Duplicate work in the additional catalogue.')
    for poem in additional:
        patches = overrides.get(poem['id'], {})
        if any(not any(word in line['text'] for line in poem['lines']) for word in patches):
            raise ValueError((poem['id'], 'unmatched pinyin override'))

    content = {'references': reference, 'additional': additional}
    raw = (json.dumps(content, ensure_ascii=False, separators=(',', ':')) + '\n').encode('utf-8')
    manifest = {
        'packId': 'poemsprout.classics', 'version': 1, 'schemaVersion': 1,
        'licenseSummary': f'Public-domain poems. Selected Tang transcriptions: chinese-poetry {UPSTREAM_REVISION} (MIT).',
        'entries': [{'file': 'poems_155.json', 'itemCount': 155, 'sha256': hashlib.sha256(raw).hexdigest()}],
    }
    RESOURCES.mkdir(parents=True, exist_ok=True)
    (RESOURCES / 'poems_155.json').write_bytes(raw)
    (RESOURCES / 'poem_catalogue_manifest.json').write_text(json.dumps(manifest, indent=2) + '\n', encoding='utf-8')
    print('Verified 155 unique catalogue entries: 20 original, 135 added, 75 on the 2022 list.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('anthology', type=Path, help='Pinned chinese-poetry 全唐诗/唐诗三百首.json')
    build(parser.parse_args().anthology)
