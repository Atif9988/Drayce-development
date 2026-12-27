"""Check test-only package layout, exact sources and disabled configuration."""
from pathlib import Path
import xml.etree.ElementTree as ET
root = ET.parse("build/DrayceContentionSandbox.rbxlx").getroot()
servers = [x for x in root.iter("Item") if x.attrib.get("class") == "ServerScriptService"]
assert len(servers) == 1
def name(item):
    return item.findtext("./Properties/string[@name='Name']")
items = {name(x): x for x in servers[0].findall("./Item")}
assert set(items) == {"DrayceDevelopment", "ContentionHarness", "ContentionTest"}
assert items["ContentionTest"].attrib["class"] == "Script"
assert items["ContentionHarness"].attrib["class"] == "ModuleScript"
assert len([x for x in root.iter("Item") if x.attrib.get("class") == "Script"]) == 1
for node, path in [("ContentionTest", "examples/roblox/contention.server.luau"), ("ContentionHarness", "examples/standalone/ContentionHarness.luau")]:
    sources = [p for p in items[node].findall("./Properties/*") if p.attrib.get("name") == "Source" and p.tag in {"string", "ProtectedString"}]
    assert len(sources) == 1 and sources[0].text == Path(path).read_text()
source = Path("examples/roblox/contention.server.luau").read_text()
for marker in ("local EXPECTED_UNIVERSE_ID = 0", "local EXPECTED_PLACE_ID = 0", 'local TEST_ID = ""', 'local ROLE = ""', "RunService:IsStudio()"):
    assert marker in source
print("Guarded contention sandbox exact sources and disabled defaults verified")
