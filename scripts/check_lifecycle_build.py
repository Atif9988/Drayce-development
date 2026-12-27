"""Ensure the separate player event example is local Studio only and memory backed."""
from pathlib import Path
import xml.etree.ElementTree as ET

root = ET.parse("build/DrayceLifecycleEvents.rbxlx").getroot()
scripts = [x for x in root.iter("Item") if x.attrib.get("class") == "Script"]
assert len(scripts) == 1
script = scripts[0]
assert script.findtext("./Properties/string[@name='Name']") == "LifecycleEvents"
source = next(p.text for p in script.findall("./Properties/*") if p.attrib.get("name") == "Source")
assert source == Path("examples/roblox/lifecycle-events.server.luau").read_text()
for marker in ("RunService:IsStudio()", "game.GameId ~= 0", "game.PlaceId ~= 0", "Players.PlayerAdded:Connect", "Players.PlayerRemoving:Connect", "game:BindToClose", "manager.Pump"):
    assert marker in source, marker
assert "DataStoreService" not in source and "GetDataStore" not in source
print("Local-only lifecycle event example source verified")
