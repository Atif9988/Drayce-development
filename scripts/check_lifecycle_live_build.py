"""Check isolated lifecycle test build and default guards, not live execution."""
from pathlib import Path
import xml.etree.ElementTree as ET
root = ET.parse("build/DrayceLifecycleLiveSandbox.rbxlx").getroot()
scripts = [x for x in root.iter("Item") if x.attrib.get("class") == "Script"]
assert len(scripts) == 1
script = scripts[0]
assert script.findtext("./Properties/string[@name='Name']") == "LifecycleLive"
source = next(p.text for p in script.findall("./Properties/*") if p.attrib.get("name") == "Source")
assert source == Path("examples/roblox/lifecycle-live.server.luau").read_text()
for marker in ('local EXPECTED_UNIVERSE_ID = 0', 'local EXPECTED_PLACE_ID = 0', 'local TEST_ID = ""',
               'RunService:IsStudio()', 'DrayceV05LifecycleSandbox_v1', 'options.UseCache = false',
               'assert(raw == nil', 'Players.PlayerRemoving:Connect', 'game:BindToClose'):
    assert marker in source, marker
print("Guarded live lifecycle test source verified (unarmed by default)")
