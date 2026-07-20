#!/usr/bin/env python3
import sys
from html.parser import HTMLParser

class HTMLTextExtractor(HTMLParser):
    def __init__(self):
        super().__init__()
        self.result = []
        self.ignore = False

    def handle_starttag(self, tag, attrs):
        if tag in ["style", "script", "head"]:
            self.ignore = True
        elif tag in ["p", "div", "tr", "h1", "h2", "h3", "h4", "h5", "h6", "br", "li"]:
            self.result.append("\n")

    def handle_endtag(self, tag):
        if tag in ["style", "script", "head"]:
            self.ignore = False
        elif tag in ["p", "div", "tr", "li"]:
            self.result.append("\n")

    def handle_data(self, data):
        if not self.ignore:
            self.result.append(data)

    def get_text(self):
        raw = "".join(self.result)
        lines = [line.strip() for line in raw.split("\n")]
        filtered = []
        last_empty = False
        for line in lines:
            if line:
                filtered.append(line)
                last_empty = False
            else:
                if not last_empty:
                    filtered.append("")
                    last_empty = True
        return "\n".join(filtered).strip()

if __name__ == '__main__':
    parser = HTMLTextExtractor()
    parser.feed(sys.stdin.read())
    print(parser.get_text())
