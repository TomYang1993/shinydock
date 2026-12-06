"""Adds (or replaces) one release in a Sparkle appcast.

  appcast.py <appcast.xml> <version> <build> <zip url> '<sign_update output>'

sign_update prints: sparkle:edSignature="..." length="..."
"""
import re, sys
from email.utils import formatdate
from pathlib import Path

path, version, build, url, sig = sys.argv[1:6]
assert re.fullmatch(r'sparkle:edSignature="[^"]+" length="\d+"', sig.strip()), sig
feed = Path(path)
text = feed.read_text() if feed.exists() else """<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>SmartDock</title>
    <link>https://tomyang1993.github.io/smartdock/appcast.xml</link>
  </channel>
</rss>
"""
item = f"""    <item>
      <title>SmartDock {version}</title>
      <pubDate>{formatdate(usegmt=True)}</pubDate>
      <sparkle:version>{build}</sparkle:version>
      <sparkle:shortVersionString>{version}</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>15.0</sparkle:minimumSystemVersion>
      <sparkle:releaseNotesLink>https://github.com/TomYang1993/smartdock/releases/tag/v{version}</sparkle:releaseNotesLink>
      <enclosure url="{url}" type="application/octet-stream" {sig.strip()}/>
    </item>
"""
# Re-running a release replaces its entry; newest goes first.
text = re.sub(rf"    <item>\n      <title>SmartDock {re.escape(version)}</title>.*?</item>\n", "", text, flags=re.S)
text = re.sub(r"(  </channel>|(?=    <item>))", lambda m: item + m.group(0), text, count=1)
feed.write_text(text)
