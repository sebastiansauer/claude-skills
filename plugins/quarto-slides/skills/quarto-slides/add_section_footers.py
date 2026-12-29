#!/usr/bin/env python3
"""Setzt pro Folie einen ::: footer :::-Block mit dem aktuellen Buchabschnitt.

Aufruf:
  add_section_footers.py deck.qmd
      Fußzeile = Abschnittstitel als Text.
  add_section_footers.py deck.qmd --buch-url https://.../kapitel.html
      Fußzeile = Link auf den Buchabschnitt. Die Anker werden aus der
      veröffentlichten Seite gelesen oder, mit --buch-html datei.html,
      aus dem lokal gerenderten Kapitel.

Regel:
- Jede Level-1-Überschrift ("# Titel {.center}") ist eine Abschnitts-Trennfolie:
  bekommt footer=false, der Titel wird als aktueller Abschnittstitel gemerkt.
- Jede Level-2-Überschrift ("## ...") ist eine Inhaltsfolie: bekommt am Ende ihres
  Inhalts (vor der nächsten Überschrift) den footer-Block.
- Linkziel, das erste passende gilt:
    1. Attribut buch="anker" an der Folienüberschrift (an einer Trennfolie
       gilt es für den ganzen Abschnitt),
    2. Unterkapitel des aktuellen Abschnitts mit demselben Titel wie die Folie,
    3. der aktuelle Abschnitt,
    4. das Kapitel (mit Warnung, wenn der Abschnitt im Buch fehlt).
- Wiederholbar: selbst gesetzte footer-Blöcke werden ersetzt, von Hand
  geschriebene andere bleiben stehen.
- YAML-Kopf und Code-Fences (``` ... ```) werden übersprungen, damit "# Kommentar"
  nicht als Überschrift fehlinterpretiert wird.
"""
import argparse
import re
import sys
import urllib.request
from html.parser import HTMLParser

HEADING_RE = re.compile(r'^(#{1,2})(?!#)\s+(.*)$')
ATTRS_RE = re.compile(r'\s*\{([^{}]*)\}\s*$')
FOOTER_RE = re.compile(r'^:::+\s*(?:footer|\{\.footer\})\s*$')
BUCH_RE = re.compile(r'(?:^|\s)buch="?#?([^"\s]+)"?')


class BookParser(HTMLParser):
    """Sammelt (Ebene, Anker, Titel) aller Überschriften eines Quarto-Kapitels."""

    def __init__(self):
        super().__init__()
        self.headings = []
        self.chapter = ''
        self._section_id = None
        self._current = None  # [Ebene, Anker, Textteile]
        self._skip = 0        # Tiefe innerhalb von Kapitelnummer oder Badge

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        classes = (attrs.get('class') or '').split()
        if tag == 'section':
            self._section_id = attrs.get('id')
        elif re.fullmatch(r'h[1-6]', tag):
            is_title = tag == 'h1' and 'title' in classes
            anchor = attrs.get('data-anchor-id') or self._section_id
            if is_title or (anchor and 'anchored' in classes):
                self._current = [1 if is_title else int(tag[1]),
                                 None if is_title else anchor, []]
        elif self._current and tag == 'span':
            if self._skip or any(c in ('header-section-number', 'chapter-number')
                                 or c.endswith('badge') for c in classes):
                self._skip += 1

    def handle_endtag(self, tag):
        if tag == 'span' and self._skip:
            self._skip -= 1
        elif self._current and re.fullmatch(r'h[1-6]', tag):
            level, anchor, parts = self._current
            title = ' '.join(''.join(parts).split())
            if anchor is None:
                self.chapter = self.chapter or title
            else:
                self.headings.append((level, anchor, title))
            self._current, self._skip = None, 0

    def handle_data(self, data):
        if self._current and not self._skip:
            self._current[2].append(data)


class Book:
    def __init__(self, html, url):
        parser = BookParser()
        parser.feed(html)
        self.url = url.split('#')[0]
        self.headings = parser.headings
        self.chapter = parser.chapter or 'Zum Kapitel'
        if not self.headings:
            sys.exit('Keine Überschriften mit Anker im Buch-HTML gefunden.')

    def section(self, title):
        """Index der Überschrift mit diesem Titel, höchste Gliederungsebene zuerst."""
        hits = [(h[0], i) for i, h in enumerate(self.headings) if norm(h[2]) == norm(title)]
        return min(hits)[1] if hits else None

    def anchor(self, attrs, where, warnings):
        """Index der per buch="anker" genannten Überschrift, sonst None."""
        m = BUCH_RE.search(attrs)
        if not m:
            return None
        for i, heading in enumerate(self.headings):
            if heading[1] == m.group(1):
                return i
        warnings.append(f'Anker "{m.group(1)}" fehlt im Buch ("{where}")')
        return None

    def subsection(self, index, title):
        """Überschrift mit diesem Titel innerhalb des Abschnitts `index`."""
        level = self.headings[index][0]
        for heading in self.headings[index + 1:]:
            if heading[0] <= level:
                return None
            if norm(heading[2]) == norm(title):
                return heading
        return None

    def link(self, text, anchor=None):
        target = f'{self.url}#{anchor}' if anchor else self.url
        return f'[{text}]({target}){{target="_blank"}}'


def norm(title):
    """Titel vergleichbar machen: ohne Auszeichnung, Satzzeichen und Großschreibung."""
    return re.sub(r'[\W_]+', '', title).lower()


def html_title_to_md(title):
    title = re.sub(r'\\\((.*?)\\\)', r'$\1$', title)
    return title.replace('[', r'\[').replace(']', r'\]')


def split_heading(rest):
    m = ATTRS_RE.search(rest)
    return (rest[:m.start()].strip(), m.group(1)) if m else (rest.strip(), '')


def add_footer_false(line):
    if 'footer=false' in line:
        return line
    body = line.rstrip('\n')
    m = ATTRS_RE.search(body)
    if m:
        attrs = f'{m.group(1).strip()} footer=false'.strip()
        return f'{body[:m.start()]} {{{attrs}}}\n'
    return f'{body.rstrip()} {{footer=false}}\n'


def split_slides(lines):
    """Zerlegt das Deck in [(Überschriftszeile | None, Folgezeilen)]."""
    slides = [(None, [])]
    in_fence = False
    in_yaml = bool(lines) and lines[0].strip() == '---'
    for i, line in enumerate(lines):
        if in_yaml:
            in_yaml = i == 0 or line.strip() not in ('---', '...')
        elif line.lstrip().startswith('```'):
            in_fence = not in_fence
        elif not in_fence and HEADING_RE.match(line):
            slides.append((line, []))
            continue
        slides[-1][1].append(line)
    return slides


def remove_own_footer(body, title, book):
    """Entfernt selbst gesetzte footer-Blöcke. Gibt (Zeilen, fremder_footer) zurück."""
    out, foreign, i = [], False, 0
    while i < len(body):
        if FOOTER_RE.match(body[i]):
            end = next((j for j in range(i + 1, len(body))
                        if re.match(r'^:::+\s*$', body[j])), None)
            if end is not None:
                text = ''.join(body[i + 1:end]).strip()
                if text == title or (book and f']({book.url}' in text):
                    i = end + 1
                    continue
            foreign = True
        out.append(body[i])
        i += 1
    return out, foreign


def footer_text(slide_title, attrs, title, index, book, warnings):
    if not book:
        return title
    own = book.anchor(attrs, slide_title, warnings)
    if own is not None:
        _, anchor, text = book.headings[own]
        return book.link(html_title_to_md(text), anchor)
    if index is not None:
        sub = book.subsection(index, slide_title)
        if sub:
            return book.link(html_title_to_md(sub[2]), sub[1])
        _, anchor, text = book.headings[index]
        # Titel des Decks behält Auszeichnung wie *kursiv*, wenn er dem Buch entspricht
        return book.link(title if norm(title) == norm(text) else html_title_to_md(text), anchor)
    return book.link(html_title_to_md(book.chapter))


def process(lines, book=None):
    output, warnings = [], []
    title = index = None
    for heading, body in split_slides(lines):
        if heading is None:
            output += body
            continue
        marks, rest = HEADING_RE.match(heading).groups()
        text, attrs = split_heading(rest)
        if len(marks) == 1:
            title = text
            index = None
            if book:
                index = book.anchor(attrs, title, warnings)
                if index is None:
                    index = book.section(title)
            if book and index is None:
                warnings.append(f'Abschnitt "{title}" fehlt im Buch, Link geht auf das Kapitel')
            output += [add_footer_false(heading)] + body
            continue
        output.append(heading)
        body, foreign = remove_own_footer(body, title, book)
        if foreign or 'footer=false' in attrs or not (title or book):
            output += body
            continue
        while body and not body[-1].strip():
            body.pop()
        if body and not body[-1].endswith('\n'):
            body[-1] += '\n'
        footer = footer_text(text, attrs, title, index, book, warnings)
        output += body + ['\n', '::: footer\n', f'{footer}\n', ':::\n', '\n']
    return output, warnings


def main():
    ap = argparse.ArgumentParser(description='Fußzeilen mit Buchabschnitt setzen')
    ap.add_argument('deck')
    ap.add_argument('--buch-url', help='veröffentlichte Adresse des Kapitels (.html)')
    ap.add_argument('--buch-html', help='lokal gerendertes Kapitel, Quelle der Anker')
    args = ap.parse_args()
    if args.buch_html and not args.buch_url:
        ap.error('--buch-html braucht --buch-url als Linkziel')

    book = None
    if args.buch_url:
        if args.buch_html:
            with open(args.buch_html, encoding='utf-8') as f:
                html = f.read()
        else:
            try:
                with urllib.request.urlopen(args.buch_url, timeout=30) as r:
                    html = r.read().decode('utf-8')
            except OSError as e:
                sys.exit(f'{args.buch_url} nicht lesbar ({e}). Alternativ --buch-html angeben.')
        book = Book(html, args.buch_url)

    with open(args.deck, encoding='utf-8') as f:
        lines = f.readlines()
    new_lines, warnings = process(lines, book)
    with open(args.deck, 'w', encoding='utf-8') as f:
        f.writelines(new_lines)
    for w in warnings:
        print(f'WARNUNG: {w}')
    print(f'{args.deck}: done ({len(lines)} -> {len(new_lines)} Zeilen)')


if __name__ == '__main__':
    main()
