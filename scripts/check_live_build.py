"""Verify the isolated test artifact is disabled by default, not the demo."""
import xml.etree.ElementTree as ET
root = ET.parse("build/DrayceDataStoreSandbox.rbxlx").getroot()
scripts = [x for x in root.iter("Item") if x.attrib.get("class") == "Script"]
assert len(scripts) == 1
script = scripts[0]
assert script.findtext("./Properties/string[@name='Name']") == "LiveTest"
sources = [p for p in script.findall("./Properties/*") if p.attrib.get("name") == "Source" and p.tag in {"string", "ProtectedString"}]
assert len(sources) == 1, "Expected one script source property"
source = sources[0].text
assert source
for marker in ("local EXPECTED_UNIVERSE_ID = 0", "local EXPECTED_PLACE_ID = 0", 'local TEST_ID = ""', "RunService:IsStudio()"):
    assert marker in source, marker
print("Isolated live test build verified (disabled by default)")
