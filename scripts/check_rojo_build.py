"""Check the generated Roblox XML instance hierarchy, not runtime behavior."""
from pathlib import Path
import xml.etree.ElementTree as ET

EXPECTED = {"TableUtils", "Signal", "RateLimiter", "Retry", "DataValidator", "ResourceManager", "Persistence"}

def name(item):
    return item.findtext("./Properties/string[@name='Name']")

def source(item):
    matches = [p for p in item.findall("./Properties/*") if p.attrib.get("name") == "Source"]
    assert len(matches) == 1
    return matches[0].text

def verify_package(item):
    assert item.attrib.get("class") == "ModuleScript"
    assert name(item) == "DrayceDevelopment"
    children = item.findall("./Item")
    assert {name(child) for child in children} == EXPECTED
    assert all(child.attrib.get("class") == "ModuleScript" for child in children)
    assert len(children) == len(EXPECTED)
    assert source(item) == Path('src/Utilities/init.luau').read_text()
    for child in children:
        assert source(child) == Path(f'src/Utilities/{name(child)}.luau').read_text(), name(child)

model = ET.parse(Path("build/DrayceDevelopment.rbxmx")).getroot()
roots = model.findall("./Item")
assert len(roots) == 1
verify_package(roots[0])
demo = ET.parse(Path("build/DrayceDevelopmentDemo.rbxlx")).getroot()
servers = [item for item in demo.iter("Item") if item.attrib.get("class") == "ServerScriptService"]
assert len(servers) == 1
children = servers[0].findall("./Item")
package = [item for item in children if name(item) == "DrayceDevelopment"]
assert len(package) == 1
verify_package(package[0])
scripts = [item for item in children if name(item) == "Demo"]
assert len(scripts) == 1 and scripts[0].attrib.get("class") == "Script"
assert source(scripts[0]) == Path("examples/roblox/demo.server.luau").read_text()
print("Rojo model and demo instance structure and embedded source verified")
